# Golden Test Users Credentials

**Run ID:** e2e_20260605_golden_001  
**Password:** SecureTest123!@  
**Created:** 2025-06-05

---

## User Credentials

### 1. Super Admin
- **Email:** superadmin.e2e.20260605@alumni-test.local
- **Password:** SecureTest123!@
- **Role:** super_admin
- **Approval Status:** approved
- **Email Verified:** true
- **Purpose:** Test super admin functionality, user management, system settings

### 2. Admin
- **Email:** admin.e2e.20260605@alumni-test.local
- **Password:** SecureTest123!@
- **Role:** admin
- **Approval Status:** approved
- **Email Verified:** true
- **Purpose:** Test admin functionality, approval workflows, content moderation

### 3. Alumni Mentor 1
- **Email:** alumni.mentor1.e2e.20260605@alumni-test.local
- **Password:** SecureTest123!@
- **Role:** alumni
- **Approval Status:** approved
- **Email Verified:** true
- **Is Mentor:** true
- **Specialization:** React, Node.js, System Design, Career Guidance
- **Experience:** 10 years
- **Purpose:** Test mentorship features, mentor profile, mentoring sessions

### 4. Alumni Mentor 2
- **Email:** alumni.mentor2.e2e.20260605@alumni-test.local
- **Password:** SecureTest123!@
- **Role:** alumni
- **Approval Status:** approved
- **Email Verified:** true
- **Is Mentor:** true
- **Specialization:** Machine Learning, Deep Learning, Python, Data Science, AI Ethics
- **Experience:** 8 years
- **Purpose:** Test mentorship features, AI/ML mentoring, mentor search

### 5. Student Approved
- **Email:** student.approved.e2e.20260605@alumni-test.local
- **Password:** SecureTest123!@
- **Role:** student
- **Approval Status:** approved
- **Email Verified:** true
- **Graduation Year:** 2026
- **Department:** Computer Science
- **Purpose:** Test approved student features, job applications, mentorship requests

### 6. Student Pending
- **Email:** student.pending.e2e.20260605@alumni-test.local
- **Password:** SecureTest123!@
- **Role:** student
- **Approval Status:** pending
- **Email Verified:** false
- **Graduation Year:** 2026
- **Department:** Mechanical Engineering
- **Purpose:** Test pending approval workflow, unverified user restrictions

### 7. Student Unverified
- **Email:** student.unverified.e2e.20260605@alumni-test.local
- **Password:** SecureTest123!@
- **Role:** student
- **Approval Status:** pending
- **Email Verified:** false
- **Graduation Year:** 2027
- **Department:** Electrical Engineering
- **Purpose:** Test unverified user restrictions, email verification flow

### 8. Employer Verified
- **Email:** employer.verified.e2e.20260605@alumni-test.local
- **Password:** SecureTest123!@
- **Role:** employer
- **Approval Status:** approved
- **Email Verified:** true
- **Company Verified:** true
- **Company:** Verified Company Inc
- **Job Title:** HR Manager
- **Purpose:** Test verified employer features, job posting, candidate management

### 9. Employer Unverified
- **Email:** employer.unverified.e2e.20260605@alumni-test.local
- **Password:** SecureTest123!@
- **Role:** employer
- **Approval Status:** approved
- **Email Verified:** true
- **Company Verified:** false
- **Company:** Unverified Company LLC
- **Job Title:** Recruiter
- **Purpose:** Test unverified employer restrictions, company verification flow

### 10. Student Additional
- **Email:** student.additional.e2e.20260605@alumni-test.local
- **Password:** SecureTest123!@
- **Role:** student
- **Approval Status:** approved
- **Email Verified:** true
- **Graduation Year:** 2025
- **Department:** Information Technology
- **Purpose:** Test connections, messaging, group features with other users

---

## Usage Instructions

### For E2E Testing

1. **Login with Super Admin** to test admin functionality
2. **Login with Admin** to test approval workflows
3. **Login with Alumni Mentors** to test mentorship features
4. **Login with Students** to test student features
5. **Login with Employers** to test job posting and management

### For Manual Testing

Use these credentials to manually test the application:
- Test different role-based access
- Test approval/verification workflows
- Test mentorship features
- Test job posting and applications
- Test messaging and connections

### For Playwright Tests

Update your test fixtures to use these credentials:
```typescript
// tests/fixtures/users.ts
export const goldenUsers = {
  superAdmin: {
    email: 'superadmin.e2e.20260605@alumni-test.local',
    password: 'SecureTest123!@',
  },
  admin: {
    email: 'admin.e2e.20260605@alumni-test.local',
    password: 'SecureTest123!@',
  },
  // ... other users
};
```

---

## Security Notes

⚠️ **IMPORTANT SECURITY REMINDERS:**

1. **Never use these credentials in production**
2. **Never commit this file to version control** (already in .gitignore)
3. **Change passwords if this file is accidentally exposed**
4. **Use environment variables for credentials in CI/CD**
5. **Rotate credentials regularly**
6. **Delete these users after testing is complete**

---

## Cleanup

To clean up these test users, run the E2E cleanup script:

```sql
SELECT * FROM cleanup_e2e_data('e2e_20260605_golden_001', false, false);
```

This will:
- Delete all test data with the run ID
- Clear e2e_run_id flags from profiles
- Clear e2e_run_id from auth.users metadata
- Verify cleanup was successful

---

## User Matrix

| # | Email | Role | Approved | Verified | Mentor | Company Verified | Purpose |
|---|-------|------|----------|----------|--------|------------------|---------|
| 1 | superadmin.e2e.20260605@alumni-test.local | super_admin | ✅ | ✅ | ❌ | N/A | Super admin features |
| 2 | admin.e2e.20260605@alumni-test.local | admin | ✅ | ✅ | ❌ | N/A | Admin features |
| 3 | alumni.mentor1.e2e.20260605@alumni-test.local | alumni | ✅ | ✅ | ✅ | N/A | Mentorship (React/Node) |
| 4 | alumni.mentor2.e2e.20260605@alumni-test.local | alumni | ✅ | ✅ | ✅ | N/A | Mentorship (AI/ML) |
| 5 | student.approved.e2e.20260605@alumni-test.local | student | ✅ | ✅ | ❌ | N/A | Approved student |
| 6 | student.pending.e2e.20260605@alumni-test.local | student | ❌ | ❌ | ❌ | N/A | Pending approval |
| 7 | student.unverified.e2e.20260605@alumni-test.local | student | ❌ | ❌ | ❌ | N/A | Unverified email |
| 8 | employer.verified.e2e.20260605@alumni-test.local | employer | ✅ | ✅ | ❌ | ✅ | Verified employer |
| 9 | employer.unverified.e2e.20260605@alumni-test.local | employer | ✅ | ✅ | ❌ | ❌ | Unverified employer |
| 10 | student.additional.e2e.20260605@alumni-test.local | student | ✅ | ✅ | ❌ | N/A | Additional student |

---

## Role Distribution

- **Super Admin:** 1 user
- **Admin:** 1 user
- **Alumni (Mentors):** 2 users
- **Students:** 3 users (1 approved, 2 pending)
- **Employers:** 2 users (1 verified, 1 unverified)
- **Total:** 10 users

---

## Approval/Verification States

- **Approved & Verified:** 6 users (super_admin, admin, 2 alumni mentors, 2 employers, 1 student)
- **Pending & Unverified:** 2 users (student.pending, student.unverified)
- **Approved & Verified (Employer):** 1 user (employer.verified)
- **Approved & Unverified (Employer):** 1 user (employer.unverified)

---

## Test Coverage

These users provide coverage for:
- ✅ Super admin functionality
- ✅ Admin functionality
- ✅ Mentorship features (mentors and mentees)
- ✅ Student features (approved and pending)
- ✅ Email verification workflow
- ✅ Profile approval workflow
- ✅ Employer features (verified and unverified)
- ✅ Company verification workflow
- ✅ Job posting and management
- ✅ Connections and messaging
- ✅ Group features
- ✅ Role-based access control
- ✅ Permission testing

---

## Change Log

| Date | Version | Changes | Author |
|------|---------|---------|--------|
| 2025-06-05 | 1.0 | Initial golden test users | System |
