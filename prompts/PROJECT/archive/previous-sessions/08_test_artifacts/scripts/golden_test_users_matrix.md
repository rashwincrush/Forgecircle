# Golden Test Users Matrix

**Run ID:** e2e_20260605_golden_001  
**Password:** SecureTest123!@  
**Created:** 2025-06-05

---

## Complete User Matrix

| # | Email | Role | Approval | Email Verified | Company Verified | Is Mentor | Mentor ID | Graduation Year | Department | Company | Purpose |
|---|-------|------|----------|----------------|------------------|-----------|-----------|-----------------|------------|---------|---------|
| 1 | superadmin.e2e.20260605@alumni-test.local | super_admin | ✅ approved | ✅ true | N/A | ❌ | N/A | N/A | N/A | N/A | Super admin features, user management |
| 2 | admin.e2e.20260605@alumni-test.local | admin | ✅ approved | ✅ true | N/A | ❌ | N/A | N/A | N/A | N/A | Admin features, approval workflows |
| 3 | alumni.mentor1.e2e.20260605@alumni-test.local | alumni | ✅ approved | ✅ true | N/A | ✅ | [generated] | 2020 | Computer Science | Tech Corp | Mentorship (React/Node.js) |
| 4 | alumni.mentor2.e2e.20260605@alumni-test.local | alumni | ✅ approved | ✅ true | N/A | ✅ | [generated] | 2019 | AI | AI Labs | Mentorship (AI/ML) |
| 5 | student.approved.e2e.20260605@alumni-test.local | student | ✅ approved | ✅ true | N/A | ❌ | N/A | 2026 | Computer Science | N/A | Approved student features |
| 6 | student.pending.e2e.20260605@alumni-test.local | student | ❌ pending | ❌ false | N/A | ❌ | N/A | 2026 | Mechanical | N/A | Pending approval workflow |
| 7 | student.unverified.e2e.20260605@alumni-test.local | student | ❌ pending | ❌ false | N/A | ❌ | N/A | 2027 | Electrical | N/A | Unverified email workflow |
| 8 | employer.verified.e2e.20260605@alumni-test.local | employer | ✅ approved | ✅ true | ✅ true | ❌ | N/A | N/A | N/A | Verified Company Inc | Verified employer features |
| 9 | employer.unverified.e2e.20260605@alumni-test.local | employer | ✅ approved | ✅ true | ❌ false | ❌ | N/A | N/A | N/A | Unverified Company LLC | Unverified employer features |
| 10 | student.additional.e2e.20260605@alumni-test.local | student | ✅ approved | ✅ true | N/A | ❌ | N/A | 2025 | IT | N/A | Connections, messaging, groups |

---

## Role-Based Matrix

### Super Admin (1 user)

| Email | Approval | Verified | Can Access |
|-------|----------|----------|------------|
| superadmin.e2e.20260605@alumni-test.local | ✅ | ✅ | All features, user management, system settings, delete users |

**Test Coverage:**
- Super admin dashboard
- User approval/rejection
- User blocking/unblocking
- System settings
- Audit logs
- Role assignments

---

### Admin (1 user)

| Email | Approval | Verified | Can Access |
|-------|----------|----------|------------|
| admin.e2e.20260605@alumni-test.local | ✅ | ✅ | Admin dashboard, approval workflows, content moderation |

**Test Coverage:**
- Admin dashboard
- Profile approval
- Job approval
- Event approval
- Group approval
- Content moderation
- Reporting

---

### Alumni - Mentors (2 users)

| Email | Approval | Verified | Is Mentor | Specialization | Experience |
|-------|----------|----------|-----------|----------------|------------|
| alumni.mentor1.e2e.20260605@alumni-test.local | ✅ | ✅ | ✅ | React, Node.js, System Design | 10 years |
| alumni.mentor2.e2e.20260605@alumni-test.local | ✅ | ✅ | ✅ | ML, Deep Learning, Python | 8 years |

**Test Coverage:**
- Mentor profile creation
- Mentor search and filtering
- Mentorship requests
- Mentorship sessions
- Mentor availability
- Mentor specializations
- Mentee management

---

### Students (3 users)

| Email | Approval | Verified | Graduation Year | Department | Test Purpose |
|-------|----------|----------|-----------------|------------|--------------|
| student.approved.e2e.20260605@alumni-test.local | ✅ | ✅ | 2026 | Computer Science | Approved student features |
| student.pending.e2e.20260605@alumni-test.local | ❌ | ❌ | 2026 | Mechanical | Pending approval workflow |
| student.unverified.e2e.20260605@alumni-test.local | ❌ | ❌ | 2027 | Electrical | Unverified email workflow |

**Test Coverage:**
- Student dashboard
- Job applications
- Mentorship requests
- Event registration
- Group membership
- Profile completion
- Approval workflow
- Email verification
- Restricted access for unverified users

---

### Employers (2 users)

| Email | Approval | Verified | Company Verified | Company | Test Purpose |
|-------|----------|----------|------------------|---------|--------------|
| employer.verified.e2e.20260605@alumni-test.local | ✅ | ✅ | ✅ | Verified Company Inc | Verified employer features |
| employer.unverified.e2e.20260605@alumni-test.local | ✅ | ✅ | ❌ | Unverified Company LLC | Unverified employer features |

**Test Coverage:**
- Employer dashboard
- Job posting
- Candidate management
- Company verification
- Job application review
- Employer profile
- Restricted access for unverified companies

---

## Approval/Verification State Matrix

### Approved & Verified (7 users)

| Email | Role | Additional Attributes |
|-------|------|---------------------|
| superadmin.e2e.20260605@alumni-test.local | super_admin | Full system access |
| admin.e2e.20260605@alumni-test.local | admin | Admin access |
| alumni.mentor1.e2e.20260605@alumni-test.local | alumni | Mentor profile active |
| alumni.mentor2.e2e.20260605@alumni-test.local | alumni | Mentor profile active |
| student.approved.e2e.20260605@alumni-test.local | student | Full student access |
| employer.verified.e2e.20260605@alumni-test.local | employer | Company verified |
| student.additional.e2e.20260605@alumni-test.local | student | Full student access |

**Access Level:** Full access to all role-appropriate features

---

### Pending & Unverified (2 students)

| Email | Role | Restrictions |
|-------|------|--------------|
| student.pending.e2e.20260605@alumni-test.local | student | Cannot access most features, pending approval |
| student.unverified.e2e.20260605@alumni-test.local | student | Cannot access most features, email not verified |

**Access Level:** Restricted access, approval/verification required

---

### Approved & Unverified (1 employer)

| Email | Role | Restrictions |
|-------|------|--------------|
| employer.unverified.e2e.20260605@alumni-test.local | employer | Limited job posting, company verification required |

**Access Level:** Partial access, company verification required

---

## Feature Coverage Matrix

### Authentication & Authorization

| Feature | Test Users | Coverage |
|---------|------------|----------|
| Login | All 10 users | ✅ All roles |
| Logout | All 10 users | ✅ All roles |
| Email verification | student.pending, student.unverified | ✅ Pending states |
| Profile approval | student.pending, student.unverified | ✅ Pending states |
| Company verification | employer.unverified | ✅ Unverified employer |
| Role-based access | All 10 users | ✅ All roles |
| Super admin access | superadmin | ✅ Super admin |
| Admin access | admin | ✅ Admin |

---

### User Management

| Feature | Test Users | Coverage |
|---------|------------|----------|
| User approval | superadmin, admin | ✅ Admin roles |
| User blocking | superadmin, admin | ✅ Admin roles |
| User deletion | superadmin | ✅ Super admin only |
| Profile editing | All approved users | ✅ 7 users |
| Profile viewing | All 10 users | ✅ All users |

---

### Mentorship

| Feature | Test Users | Coverage |
|---------|------------|----------|
| Mentor profile creation | alumni.mentor1, alumni.mentor2 | ✅ Mentors |
| Mentor search | student.approved, student.additional | ✅ Students |
| Mentorship request | student.approved, student.additional | ✅ Students |
| Mentorship acceptance | alumni.mentor1, alumni.mentor2 | ✅ Mentors |
| Mentorship sessions | alumni.mentor1, alumni.mentor2 | ✅ Mentors |
| Mentorship rejection | alumni.mentor1, alumni.mentor2 | ✅ Mentors |

---

### Jobs

| Feature | Test Users | Coverage |
|---------|------------|----------|
| Job posting | employer.verified, employer.unverified | ✅ Employers |
| Job viewing | All approved users | ✅ 7 users |
| Job application | student.approved, student.additional | ✅ Students |
| Job approval | admin | ✅ Admin |
| Candidate management | employer.verified, employer.unverified | ✅ Employers |

---

### Events

| Feature | Test Users | Coverage |
|---------|------------|----------|
| Event creation | admin, alumni.mentor1, alumni.mentor2 | ✅ Multiple roles |
| Event viewing | All approved users | ✅ 7 users |
| Event registration | student.approved, student.additional | ✅ Students |
| Event approval | admin | ✅ Admin |

---

### Groups

| Feature | Test Users | Coverage |
|---------|------------|----------|
| Group creation | All approved users | ✅ 7 users |
| Group joining | All approved users | ✅ 7 users |
| Group management | Group creators | ✅ Dynamic |
| Group approval | admin | ✅ Admin |

---

### Messaging

| Feature | Test Users | Coverage |
|---------|------------|----------|
| Direct messaging | All approved users | ✅ 7 users |
| Group messaging | Group members | ✅ Dynamic |
| Connection requests | All approved users | ✅ 7 users |
| Connection acceptance | All approved users | ✅ 7 users |

---

### Notifications

| Feature | Test Users | Coverage |
|---------|------------|----------|
| Notification viewing | All 10 users | ✅ All users |
| Notification marking | All 10 users | ✅ All users |
| Notification preferences | All approved users | ✅ 7 users |

---

## Test Scenario Matrix

### Scenario 1: Super Admin Workflow

**User:** superadmin.e2e.20260605@alumni-test.local

**Steps:**
1. Login as super admin
2. View admin dashboard
3. Approve pending users (student.pending, student.unverified)
4. Block/unblock users
5. View audit logs
6. Assign admin roles
7. Delete test users

**Validates:**
- Super admin access
- User approval workflow
- User management
- Audit trail
- Role assignment

---

### Scenario 2: Admin Workflow

**User:** admin.e2e.20260605@alumni-test.local

**Steps:**
1. Login as admin
2. View admin dashboard
3. Approve pending profiles
4. Approve/reject jobs
5. Approve/reject events
6. Approve/reject groups
7. Moderate content

**Validates:**
- Admin access
- Content moderation
- Approval workflows
- Reporting

---

### Scenario 3: Mentorship Workflow

**Users:** alumni.mentor1, alumni.mentor2, student.approved, student.additional

**Steps:**
1. Students search for mentors
2. Students send mentorship requests
3. Mentors review requests
4. Mentors accept/reject requests
5. Schedule mentorship sessions
6. End mentorship relationships

**Validates:**
- Mentor search
- Mentorship requests
- Mentorship acceptance
- Session scheduling
- Relationship management

---

### Scenario 4: Job Application Workflow

**Users:** employer.verified, student.approved, student.additional

**Steps:**
1. Employer posts job
2. Students view jobs
3. Students apply for jobs
4. Employer reviews applications
5. Employer accepts/rejects applications
6. Admin approves job

**Validates:**
- Job posting
- Job viewing
- Job application
- Application review
- Job approval

---

### Scenario 5: Email Verification Workflow

**Users:** student.pending, student.unverified

**Steps:**
1. User registers
2. Email not verified
3. User cannot access features
4. User verifies email
5. User can access features

**Validates:**
- Email verification
- Restricted access
- Verification flow

---

### Scenario 6: Company Verification Workflow

**Users:** employer.unverified

**Steps:**
1. Employer registers
2. Company not verified
3. Limited job posting
4. Company verified
5. Full job posting access

**Validates:**
- Company verification
- Restricted access
- Verification flow

---

### Scenario 7: Connection & Messaging Workflow

**Users:** student.approved, student.additional, alumni.mentor1

**Steps:**
1. Users send connection requests
2. Users accept connections
3. Users send direct messages
4. Users view message threads
5. Users mark messages as read

**Validates:**
- Connection requests
- Connection acceptance
- Direct messaging
- Message threads
- Read status

---

## Access Control Matrix

### Public Access (No Auth)

| Feature | Access |
|---------|--------|
| Landing page | ✅ |
| About page | ✅ |
| Contact page | ✅ |
| Public job feed | ✅ |
| Public event feed | ✅ |

---

### Authenticated Access (Any Approved User)

| Feature | Access |
|---------|--------|
| Dashboard | ✅ |
| Profile viewing | ✅ |
| Directory browsing | ✅ |
| Job viewing | ✅ |
| Event viewing | ✅ |
| Group viewing | ✅ |
| Notifications | ✅ |

---

### Student Access

| Feature | Access |
|---------|--------|
| Job application | ✅ |
| Mentorship request | ✅ |
| Event registration | ✅ |
| Group joining | ✅ |
| Connection request | ✅ |
| Messaging | ✅ |

---

### Alumni Access

| Feature | Access |
|---------|--------|
| Mentor profile creation | ✅ |
| Job application | ✅ |
| Mentorship request | ✅ |
| Event registration | ✅ |
| Group joining | ✅ |
| Connection request | ✅ |
| Messaging | ✅ |

---

### Employer Access

| Feature | Access |
|---------|--------|
| Job posting | ✅ (limited if unverified) |
| Candidate management | ✅ |
| Event creation | ✅ |
| Group creation | ✅ |
| Connection request | ✅ |
| Messaging | ✅ |

---

### Admin Access

| Feature | Access |
|---------|--------|
| User approval | ✅ |
| Job approval | ✅ |
| Event approval | ✅ |
| Group approval | ✅ |
| Content moderation | ✅ |
| Reporting | ✅ |

---

### Super Admin Access

| Feature | Access |
|---------|--------|
| All admin features | ✅ |
| User deletion | ✅ |
| System settings | ✅ |
| Role assignment | ✅ |
| Audit logs | ✅ |

---

## Summary Statistics

### Total Users: 10

**By Role:**
- Super Admin: 1 (10%)
- Admin: 1 (10%)
- Alumni: 2 (20%)
- Students: 3 (30%)
- Employers: 2 (20%)
- Additional Student: 1 (10%)

**By Approval Status:**
- Approved: 7 (70%)
- Pending: 2 (20%)
- Unverified: 2 (20%)

**By Email Verification:**
- Verified: 7 (70%)
- Unverified: 2 (20%)

**By Mentor Status:**
- Mentors: 2 (20%)
- Non-mentors: 8 (80%)

**By Company Verification:**
- Verified: 1 (10%)
- Unverified: 1 (10%)
- N/A: 8 (80%)

---

## Test Coverage Summary

| Category | Features Covered | Test Users |
|----------|------------------|------------|
| Authentication | 7 | 10 |
| Authorization | 8 | 10 |
| User Management | 6 | 2 |
| Mentorship | 6 | 4 |
| Jobs | 5 | 4 |
| Events | 4 | 5 |
| Groups | 4 | 7 |
| Messaging | 5 | 7 |
| Notifications | 3 | 10 |
| **Total** | **48** | **10** |

---

## Usage Notes

### For E2E Testing

Use these users in Playwright tests by referencing their email and password:
```typescript
const superAdmin = {
  email: 'superadmin.e2e.20260605@alumni-test.local',
  password: 'SecureTest123!@',
};
```

### For Manual Testing

Log in with each user to test role-specific features:
1. Test super admin features with superadmin
2. Test admin features with admin
3. Test mentorship with alumni mentors and students
4. Test job posting with employers
5. Test approval workflows with pending users

### For API Testing

Use these users to test API endpoints with different roles:
- Test admin-only endpoints with superadmin and admin
- Test role-restricted endpoints with appropriate users
- Test unverified user restrictions with pending users

---

## Cleanup

To clean up these test users, run:
```sql
SELECT * FROM cleanup_e2e_data('e2e_20260605_golden_001', false, false);
```

This will remove all test data while preserving legitimate data.
