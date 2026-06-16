# FORGECIRCLE DATABASE ACCESS UNBLOCK GUIDE

**Purpose:** This guide provides exact executable steps to unblock database access for E2E testing, test data seeding, and DB/RLS verification.

**Target Audience:** Developers, QA engineers, DevOps engineers  
**Prerequisites:** Supabase CLI installed, Supabase project access, PostgreSQL client (psql)  
**Estimated Time:** 15-30 minutes

---

## TABLE OF CONTENTS

1. [Prerequisites](#prerequisites)
2. [Required Supabase CLI Commands](#required-supabase-cli-commands)
3. [Required `.env` Variables](#required-env-variables)
4. [Test Data Seeding](#test-data-seeding)
5. [DB/RLS Verification](#dbrls-verification)
6. [Cleanup](#cleanup)
7. [Troubleshooting](#troubleshooting)

---

## PREREQUISITES

### 1. Install Supabase CLI

```bash
# macOS
brew install supabase/tap/supabase

# Linux
curl -fsSL https://supabase.com/install.sh | bash

# Windows
winget install Supabase.SupabaseCLI
```

### 2. Link to Supabase Project

```bash
cd /path/to/Alumni-Standalone
supabase link --project-ref YOUR_PROJECT_REF
```

**Where to find PROJECT_REF:**
- Go to https://supabase.com/dashboard
- Select your project
- Settings → General → Project Reference (looks like `abc123xyz`)

### 3. Authenticate with Supabase

```bash
supabase login
```

This will open a browser window for authentication.

### 4. Verify Connection

```bash
supabase status
```

Expected output:
```
API URL: https://abc123xyz.supabase.co
DB URL: postgresql://postgres.xxxx@aws-0-us-east-1.pooler.supabase.com:6543/postgres
Studio URL: https://supabase.com/dashboard/project/abc123xyz
```

---

## REQUIRED SUPABASE CLI COMMANDS

### Execute SQL Scripts

```bash
# Seed test data
supabase db execute --file scripts/e2e/seed-golden-test-data.sql

# Verify DB/RLS
supabase db execute --file scripts/e2e/verify-db-rls-after-ui-actions.sql

# Cleanup test data
supabase db execute --file scripts/e2e/cleanup-golden-test-data.sql
```

### Create Supabase Auth Users (if needed)

```bash
# Create student user
supabase auth signup \
  --email e2e.student@forgecircle.test \
  --password YOUR_SECURE_PASSWORD \
  --data '{"display_name": "E2E Student", "email_confirm": true}'

# Create alumni user
supabase auth signup \
  --email e2e.alumni@forgecircle.test \
  --password YOUR_SECURE_PASSWORD \
  --data '{"display_name": "E2E Alumni", "email_confirm": true}'

# Create employer user
supabase auth signup \
  --email e2e.employer@forgecircle.test \
  --password YOUR_SECURE_PASSWORD \
  --data '{"display_name": "E2E Employer", "email_confirm": true}'

# Create admin user
supabase auth signup \
  --email e2e.admin@forgecircle.test \
  --password YOUR_SECURE_PASSWORD \
  --data '{"display_name": "E2E Admin", "email_confirm": true}'

# Create super_admin user
supabase auth signup \
  --email e2e.superadmin@forgecircle.test \
  --password YOUR_SECURE_PASSWORD \
  --data '{"display_name": "E2E Super Admin", "email_confirm": true}'

# Create pending user
supabase auth signup \
  --email e2e.pending@forgecircle.test \
  --password YOUR_SECURE_PASSWORD \
  --data '{"display_name": "E2E Pending User", "email_confirm": true}'

# Create rejected user
supabase auth signup \
  --email e2e.rejected@forgecircle.test \
  --password YOUR_SECURE_PASSWORD \
  --data '{"display_name": "E2E Rejected User", "email_confirm": true}'

# Create mentor user
supabase auth signup \
  --email e2e.mentor@forgecircle.test \
  --password YOUR_SECURE_PASSWORD \
  --data '{"display_name": "E2E Mentor", "email_confirm": true}'

# Create student2 user
supabase auth signup \
  --email e2e.student2@forgecircle.test \
  --password YOUR_SECURE_PASSWORD \
  --data '{"display_name": "E2E Student 2", "email_confirm": true}'

# Create alumni2 user
supabase auth signup \
  --email e2e.alumni2@forgecircle.test \
  --password YOUR_SECURE_PASSWORD \
  --data '{"display_name": "E2E Alumni 2", "email_confirm": true}'
```

### Alternative: Create Users via UI Registration Flow

If Supabase CLI auth commands are not available, create users manually:

1. Open the application in a browser
2. Navigate to `/register`
3. Register each test user with their respective role
4. Use the `.env.e2e` credentials for each user
5. After registration, the SQL script will update their profiles

---

## REQUIRED `.env` VARIABLES

### Update `.env.e2e` File

Located at: `frontend/.env.e2e`

```bash
# Supabase Configuration
REACT_APP_SUPABASE_URL=https://YOUR_PROJECT_REF.supabase.co
REACT_APP_SUPABASE_ANON_KEY=YOUR_ANON_KEY

# E2E Test User Credentials
E2E_STUDENT_EMAIL=e2e.student@forgecircle.test
E2E_STUDENT_PASSWORD=YOUR_SECURE_PASSWORD

E2E_ALUMNI_EMAIL=e2e.alumni@forgecircle.test
E2E_ALUMNI_PASSWORD=YOUR_SECURE_PASSWORD

E2E_EMPLOYER_EMAIL=e2e.employer@forgecircle.test
E2E_EMPLOYER_PASSWORD=YOUR_SECURE_PASSWORD

E2E_ADMIN_EMAIL=e2e.admin@forgecircle.test
E2E_ADMIN_PASSWORD=YOUR_SECURE_PASSWORD

E2E_SUPER_ADMIN_EMAIL=e2e.superadmin@forgecircle.test
E2E_SUPER_ADMIN_PASSWORD=YOUR_SECURE_PASSWORD

E2E_PENDING_EMAIL=e2e.pending@forgecircle.test
E2E_PENDING_PASSWORD=YOUR_SECURE_PASSWORD

E2E_REJECTED_EMAIL=e2e.rejected@forgecircle.test
E2E_REJECTED_PASSWORD=YOUR_SECURE_PASSWORD

E2E_MENTOR_EMAIL=e2e.mentor@forgecircle.test
E2E_MENTOR_PASSWORD=YOUR_SECURE_PASSWORD

E2E_STUDENT2_EMAIL=e2e.student2@forgecircle.test
E2E_STUDENT2_PASSWORD=YOUR_SECURE_PASSWORD

E2E_ALUMNI2_EMAIL=e2e.alumni2@forgecircle.test
E2E_ALUMNI2_PASSWORD=YOUR_SECURE_PASSWORD

# Base URL for E2E Tests
E2E_BASE_URL=http://localhost:3000
```

**Where to find ANON_KEY:**
- Go to https://supabase.com/dashboard
- Select your project
- Settings → API → anon public key

**IMPORTANT:**
- Replace `YOUR_SECURE_PASSWORD` with actual secure test passwords
- Never use these passwords in production
- Never commit actual passwords to version control
- Use strong passwords (minimum 12 characters, mixed case, numbers, symbols)

---

## TEST DATA SEEDING

### Step 1: Update SQL Script Passwords

Edit `scripts/e2e/seed-golden-test-data.sql` and replace the placeholder passwords with your actual secure test passwords:

```sql
-- Line 18-20: Replace with actual secure password
student_password TEXT := 'YOUR_ACTUAL_SECURE_PASSWORD';

-- Line 23-25: Replace with actual secure password
alumni_password TEXT := 'YOUR_ACTUAL_SECURE_PASSWORD';

-- ... continue for all test users
```

### Step 2: Execute Seed Script

```bash
cd /path/to/Alumni-Standalone
supabase db execute --file scripts/e2e/seed-golden-test-data.sql
```

### Step 3: Verify Seed Success

```bash
supabase db execute --file scripts/e2e/verify-db-rls-after-ui-actions.sql
```

Review the output to ensure:
- All test users exist
- Rejected user has `approval_status = 'rejected'` and `is_approved = false`
- Pending user has `approval_status = 'pending'` and `is_approved = false`
- Approved users have `approval_status = 'approved'` and `is_approved = true`
- Test job, event, group, messages, and connections exist

### Step 4: Create Supabase Auth Users

Choose one method:

**Method A: Supabase CLI (Recommended)**
```bash
# Run the auth signup commands from the "Required Supabase CLI Commands" section
```

**Method B: UI Registration Flow**
1. Open http://localhost:3000/register
2. Register each test user manually
3. The SQL script will update their profiles after registration

### Step 5: Update `.env.e2e` with Actual Credentials

Ensure the `.env.e2e` file has the actual passwords you used in the SQL script and Supabase auth.

---

## DB/RLS VERIFICATION

### Run Verification Script

```bash
cd /path/to/Alumni-Standalone
supabase db execute --file scripts/e2e/verify-db-rls-after-ui-actions.sql
```

### What the Script Verifies

1. **Test Data Existence:**
   - All test users exist with correct roles
   - Rejected user has correct status (CRITICAL)
   - Pending user has correct status
   - Approved users have correct status

2. **Job Data:**
   - Test job exists with correct status

3. **Event Data:**
   - Test event exists with correct status

4. **Group Data:**
   - Test group exists with correct visibility

5. **Message Data:**
   - Messageable user pair exists

6. **Connection Data:**
   - Connection candidate pair exists

7. **RLS Policy Verification:**
   - RLS is enabled on all tables
   - RLS policies exist for critical tables
   - Policies are permissive and cover all operations

8. **Data Integrity Checks:**
   - No orphaned messages
   - No orphaned connections
   - No jobs without valid company

9. **Access Control Matrix Verification:**
   - Users have correct approval status
   - Rejected user verification (CRITICAL)
   - Pending user verification
   - Approved user verification

10. **Summary:**
    - Count of all test data

### Expected Results

All verification checks should show:
- Test users: 10
- Test jobs: 1
- Test events: 1
- Test groups: 1
- Test messages: 1
- Test connections: 1

All "PASS" checks should be green. Any "FAIL" checks need investigation.

---

## CLEANUP

### Cleanup Test Data

```bash
cd /path/to/Alumni-Standalone
supabase db execute --file scripts/e2e/cleanup-golden-test-data.sql
```

### Delete Supabase Auth Users (Optional)

```bash
# Delete test users from auth.users (requires direct DB access)
# This is optional and may not be necessary for testing
```

### Verify Cleanup

```bash
supabase db execute --file scripts/e2e/verify-db-rls-after-ui-actions.sql
```

Expected results:
- Test users: 0
- Test jobs: 0
- Test events: 0
- Test groups: 0
- Test messages: 0
- Test connections: 0

---

## TROUBLESHOOTING

### Issue: "supabase: command not found"

**Solution:** Install Supabase CLI (see Prerequisites section)

### Issue: "Project not linked"

**Solution:** Link to your Supabase project
```bash
supabase link --project-ref YOUR_PROJECT_REF
```

### Issue: "Permission denied" when executing SQL

**Solution:** Ensure you have the correct permissions on the Supabase project. You need:
- Project owner or admin role
- Database access permissions

### Issue: "User already exists" when creating auth users

**Solution:** Delete existing users first via Supabase Dashboard → Authentication → Users

### Issue: Rejected user test still fails after seeding

**Solution:** Verify the following:
1. Check that the rejected user profile has `approval_status = 'rejected'`
2. Check that `is_approved = false`
3. Check that `rejection_reason` is not null
4. Run the verification script to confirm

### Issue: RLS verification shows no policies

**Solution:** Ensure RLS is enabled on tables
```sql
ALTER TABLE profiles ENABLE ROW LEVEL SECURITY;
-- Repeat for other tables
```

### Issue: Connection to database fails

**Solution:** Check your network connection and Supabase project status
```bash
supabase status
```

If the project is paused, you may need to unpause it via the Supabase Dashboard.

---

## AUTOMATION OPTION

### Create a Shell Script for Full Setup

Create `scripts/e2e/setup-e2e-db.sh`:

```bash
#!/bin/bash

# FORGECIRCLE E2E DATABASE SETUP SCRIPT
# This script automates the full E2E database setup process

set -e

echo "Starting E2E database setup..."

# Step 1: Seed test data
echo "Step 1: Seeding test data..."
supabase db execute --file scripts/e2e/seed-golden-test-data.sql

# Step 2: Create Supabase auth users
echo "Step 2: Creating Supabase auth users..."
# Add your auth signup commands here

# Step 3: Verify setup
echo "Step 3: Verifying setup..."
supabase db execute --file scripts/e2e/verify-db-rls-after-ui-actions.sql

echo "E2E database setup complete!"
```

Make it executable:
```bash
chmod +x scripts/e2e/setup-e2e-db.sh
```

Run it:
```bash
./scripts/e2e/setup-e2e-db.sh
```

---

## SECURITY NOTES

1. **Never commit actual passwords** to version control
2. **Use separate test environment** from production
3. **Rotate test passwords** regularly
4. **Limit test user permissions** to minimum required
5. **Clean up test data** after testing is complete
6. **Monitor test user activity** in Supabase Dashboard

---

## CONTACT

If you encounter issues not covered in this guide:
1. Check Supabase documentation: https://supabase.com/docs
2. Check Supabase status: https://status.supabase.com
3. Contact ForgeCircle DevOps team

---

**Last Updated:** January 15, 2025  
**Version:** 1.0  
**Status:** Active
