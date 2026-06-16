# Testing Implementation Prompts - Step-by-Step Guide

**Project**: Alumni Standalone  
**Purpose**: Implement comprehensive E2E testing infrastructure  
**Total Prompts**: 18  
**Estimated Time**: 3-4 days

---

## Prompt 1: Complete E2E Seed System Fixes

**Objective**: Fix remaining issues in the E2E seed system to ensure reliable data seeding.

**Context**: The seed script has been refactored but still has issues with triggers, approval fields, and email_queue schema mismatch.

**Steps**:
1. Recreate the `sync_jobs_denorm_on_company_update` trigger with proper logic to handle E2E company names
2. Recreate the `set_company_on_job_insert` trigger with E2E-safe default (email-based unique name instead of "My Company")
3. Create a separate RPC function to set approval fields using service role bypass
4. Fix the email_queue schema mismatch for events (recipient_email vs expected column)
5. Run the seed script with all modules enabled: `E2E_SEED_MODULES="auth,profiles,jobs,applications,job_alerts,events,groups,connections,mentorship,messages,notifications" npm run e2e:seed`
6. Verify all tables have expected row counts
7. Run cleanup and verify no orphaned records

**Expected Outcome**: Seed script runs successfully with all modules enabled, no constraint violations, all data properly tagged with e2e_run_id.

---

## Prompt 2: Implement Automated Schema Validator

**Objective**: Create a TypeScript script that validates database schema before seeding.

**Context**: Many seeding failures were due to schema mismatches (invalid enum values, length constraints, missing columns).

**Steps**:
1. Create `frontend/tests/seed/schemaValidator.ts`
2. Implement functions to:
   - Check table existence
   - Check column existence and types
   - Extract and validate CHECK constraints (enum values)
   - Extract and validate VARCHAR length constraints
   - Extract and validate FOREIGN KEY constraints
   - List RLS policies per table
   - List triggers per table
3. Create a validation report format (JSON)
4. Add command to package.json: `"e2e:validate-schema": "npx ts-node tests/seed/schemaValidator.ts"`
5. Run validator before each seed
6. Fix any schema issues found

**Expected Outcome**: Automated schema validation that catches constraint violations before seeding attempts.

---

## Prompt 3: Implement Pre-flight Check Script

**Objective**: Create a script that verifies all prerequisites before seeding.

**Context**: Seeding failed because employer profiles lacked company_name, Auth users didn't exist, etc.

**Steps**:
1. Create `frontend/tests/seed/preflightCheck.ts`
2. Implement checks for:
   - Auth users exist (11 fixed users)
   - Profiles exist for all Auth users
   - Employer profiles have company_name
   - Reference data exists (if any)
   - No duplicate e2e_run_id in database
3. Add detailed logging for each check
4. Fail fast if any check fails
5. Add command to package.json: `"e2e:preflight": "npx ts-node tests/seed/preflightCheck.ts"`
6. Integrate into seed script (run before seeding)

**Expected Outcome**: Pre-flight validation that ensures all prerequisites are met before seeding.

---

## Prompt 4: Create Workflow Auditor Tool

**Objective**: Create a tool that scans frontend routes and database schema to map field relationships.

**Context**: Need to understand which UI fields map to which database columns to prevent mismatches.

**Steps**:
1. Create `frontend/tests/audit/workflowAuditor.ts`
2. Implement scanning of:
   - React Router routes from App.js
   - Component props and forms
   - Database schema via Supabase MCP
   - API function signatures
3. Generate mapping:
   - Route → Page → Component → Form Field → DB Column
   - API Function → RPC Function → DB Table → Columns
4. Identify mismatches:
   - Field name differences
   - Type differences
   - Missing fields
   - Extra fields
5. Generate audit report (Markdown)
6. Add command to package.json: `"e2e:audit-workflow": "npx ts-node tests/audit/workflowAuditor.ts"`

**Expected Outcome**: Automated workflow audit that identifies UI-DB field mismatches.

---

## Prompt 5: Create Context-Aware Seed Data Generator

**Objective**: Enhance seed data to be production-quality with narrative context.

**Context**: Current seed data is generic; need realistic data with relationships and context.

**Steps**:
1. Create `frontend/tests/seed/dataGenerators/`
2. Implement generators for:
   - User profiles with realistic names, companies, locations
   - Jobs with realistic titles, descriptions, requirements
   - Events with realistic themes, venues, agendas
   - Groups with realistic purposes, rules
   - Mentorship requests with realistic goals
3. Add narrative context:
   - Why each entity exists
   - Relationships between entities
   - Timeline of events
4. Ensure all constraints satisfied:
   - Valid enum values
   - Length constraints
   - Foreign key relationships
5. Add data validation before insertion
6. Update e2eSeed.ts to use generators

**Expected Outcome**: Production-quality seed data with realistic context and relationships.

---

## Prompt 6: Implement P0 Test Scenarios - Auth & Profile

**Objective**: Create E2E tests for authentication and profile completion.

**Context**: P0 critical paths that must work for the application to function.

**Steps**:
1. Create `frontend/tests/e2e/auth-profile.spec.ts`
2. Implement test scenarios:
   - User registration with email verification
   - User login with valid credentials
   - User login with invalid credentials
   - Password reset flow
   - Profile completion (all fields)
   - Profile editing
   - Profile viewing (public)
   - Role-based dashboard routing
3. Use Playwright with fixtures from `tests/fixtures/`
4. Add assertions for:
   - Successful navigation
   - Form validation
   - Data persistence
   - Permission checks
5. Run tests and verify pass rate

**Expected Outcome**: 8 passing E2E tests covering auth and profile flows.

---

## Prompt 7: Implement P0 Test Scenarios - Jobs Lifecycle

**Objective**: Create E2E tests for job posting and application flow.

**Context**: Core feature for employers and students/alumni.

**Steps**:
1. Create `frontend/tests/e2e/jobs-lifecycle.spec.ts`
2. Implement test scenarios:
   - Employer posts job (approved)
   - Employer posts job (pending approval)
   - Student browses jobs
   - Student filters jobs (location, skills)
   - Student views job details
   - Student applies with cover letter
   - Employer views applications
   - Employer sends offer letter
   - Student accepts offer
   - Student withdraws application
3. Use seeded test data from e2eSeed
4. Add assertions for:
   - Job visibility
   - Application status updates
   - Notification delivery
   - Permission checks
5. Run tests and verify pass rate

**Expected Outcome**: 10 passing E2E tests covering jobs lifecycle.

---

## Prompt 8: Implement P0 Test Scenarios - Mentorship Flow

**Objective**: Create E2E tests for mentorship request and relationship flow.

**Context**: Key feature for alumni-student networking.

**Steps**:
1. Create `frontend/tests/e2e/mentorship-lifecycle.spec.ts`
2. Implement test scenarios:
   - Alumni applies to become mentor
   - Admin approves mentor
   - Student browses mentors
   - Student views mentor profile
   - Student sends mentorship request
   - Mentor views requests
   - Mentor accepts request
   - Mentorship relationship created
   - Schedule session (Google Meet integration)
   - End mentorship relationship
3. Use seeded test data from e2eSeed
4. Add assertions for:
   - Request status updates
   - Relationship creation
   - Session scheduling
   - Notification delivery
5. Run tests and verify pass rate

**Expected Outcome**: 10 passing E2E tests covering mentorship lifecycle.

---

## Prompt 9: Implement P0 Test Scenarios - Events Flow

**Objective**: Create E2E tests for event creation and registration flow.

**Context**: Important feature for community engagement.

**Steps**:
1. Create `frontend/tests/e2e/events-lifecycle.spec.ts`
2. Implement test scenarios:
   - User creates event
   - Admin approves event
   - Event published
   - User browses events
   - User views event details
   - User registers for event
   - User views my registrations
   - User submits event feedback
   - Admin views event feedback report
   - Event archived
3. Use seeded test data from e2eSeed
4. Add assertions for:
   - Event visibility
   - Registration success
   - Feedback submission
   - Permission checks
5. Run tests and verify pass rate

**Expected Outcome**: 10 passing E2E tests covering events lifecycle.

---

## Prompt 10: Implement P0 Test Scenarios - Groups Flow

**Objective**: Create E2E tests for group creation and membership flow.

**Context**: Feature for alumni networking (employers excluded).

**Steps**:
1. Create `frontend/tests/e2e/groups-lifecycle.spec.ts`
2. Implement test scenarios:
   - User creates public group
   - User creates private group
   - Admin approves group
   - User joins public group
   - User requests to join private group
   - Group admin approves request
   - User posts in group
   - User comments on post
   - User leaves group
   - Group admin manages members
3. Use seeded test data from e2eSeed
4. Add assertions for:
   - Group visibility
   - Membership status
   - Post creation
   - Permission checks
5. Run tests and verify pass rate

**Expected Outcome**: 10 passing E2E tests covering groups lifecycle.

---

## Prompt 11: Implement P1 Test Scenarios - Admin Flows

**Objective**: Create E2E tests for admin approval and management flows.

**Context**: Critical for platform governance and content moderation.

**Steps**:
1. Create `frontend/tests/e2e/admin-flows.spec.ts`
2. Implement test scenarios:
   - Admin views pending profile approvals
   - Admin approves student profile
   - Admin approves alumni profile
   - Admin approves employer profile
   - Admin approves mentor application
   - Admin rejects profile with notes
   - Admin blocks user
   - Admin restores user
   - Admin views activity logs
   - Admin manages email templates
3. Use seeded test data from e2eSeed
4. Add assertions for:
   - Approval status updates
   - Audit log entries
   - Notification delivery
   - Permission checks
5. Run tests and verify pass rate

**Expected Outcome**: 10 passing E2E tests covering admin flows.

---

## Prompt 12: Implement P1 Test Scenarios - Messaging Flow

**Objective**: Create E2E tests for messaging and conversation flow.

**Context**: Important for user communication.

**Steps**:
1. Create `frontend/tests/e2e/messaging-lifecycle.spec.ts`
2. Implement test scenarios:
   - User sends message to another user
   - User receives message notification
   - User views conversation
   - User replies to message
   - User sends message attachment
   - User blocks user (no more messages)
   - User unblocks user
   - User deletes conversation
   - User marks messages as read
   - Real-time message delivery
3. Use seeded test data from e2eSeed
4. Add assertions for:
   - Message delivery
   - Notification delivery
   - Real-time updates
   - Permission checks
5. Run tests and verify pass rate

**Expected Outcome**: 10 passing E2E tests covering messaging lifecycle.

---

## Prompt 13: Implement RLS Policy Tests

**Objective**: Create tests to verify RLS policies work correctly per role.

**Context**: Critical for security and data access control.

**Steps**:
1. Create `frontend/tests/e2e/rls-policies.spec.ts`
2. Implement test scenarios for each table:
   - Student can only see own data
   - Alumni can see own data + public data
   - Employer can see own data + jobs data
   - Admin can see all data
   - Employer cannot access groups
   - Employer cannot access directory
3. Use Supabase client with different role contexts
4. Add assertions for:
   - Data visibility
   - Data modification permissions
   - Cross-role access prevention
5. Run tests and verify pass rate

**Expected Outcome**: Comprehensive RLS policy verification for all roles and tables.

---

## Prompt 14: Implement Constraint Validation Tests

**Objective**: Create tests to verify database constraints are enforced.

**Context**: Ensure data integrity at database level.

**Steps**:
1. Create `frontend/tests/e2e/constraints.spec.ts`
2. Implement test scenarios:
   - Invalid job status (should fail)
   - Company name too long (should fail)
   - Invalid email format (should fail)
   - Invalid phone format (should fail)
   - Duplicate unique key (should fail)
   - Null NOT NULL field (should fail)
   - Invalid enum value (should fail)
   - Foreign key violation (should fail)
3. Attempt to insert invalid data
4. Add assertions for:
   - Expected error messages
   - Constraint enforcement
   - Data integrity
5. Run tests and verify pass rate

**Expected Outcome**: All database constraints verified to be enforced correctly.

---

## Prompt 15: Implement Performance Tests

**Objective**: Create load tests to verify system performance under load.

**Context**: Ensure system can handle concurrent users.

**Steps**:
1. Update existing k6 scripts in `k6/` directory
2. Implement load test scenarios:
   - 100 concurrent users browsing jobs
   - 50 concurrent users applying to jobs
   - 20 concurrent users sending messages
   - 10 concurrent users creating events
3. Add metrics collection:
   - Response times
   - Error rates
   - Throughput
4. Run tests with: `k6 run k6/high-concurrency-login-test.js`
5. Analyze results and identify bottlenecks
6. Optimize if needed

**Expected Outcome**: Performance baseline and identification of bottlenecks.

---

## Prompt 16: Implement Accessibility Tests

**Objective**: Create tests to verify application accessibility.

**Context**: Ensure application is usable by users with disabilities.

**Steps**:
1. Create `frontend/tests/e2e/accessibility.spec.ts`
2. Implement test scenarios using axe-core:
   - Check all main pages for WCAG compliance
   - Check forms for proper labels
   - Check navigation for keyboard accessibility
   - Check images for alt text
   - Check color contrast
3. Use Playwright with axe integration
4. Add assertions for:
   - No critical accessibility violations
   - Proper ARIA labels
   - Keyboard navigation
5. Run tests and verify pass rate

**Expected Outcome**: Accessibility compliance report with no critical violations.

---

## Prompt 17: Implement Visual Regression Tests

**Objective**: Create tests to detect visual changes in the UI.

**Context**: Catch unintended visual changes during development.

**Steps**:
1. Create `frontend/tests/e2e/visual-regression.spec.ts`
2. Implement test scenarios:
   - Capture screenshots of all main pages
   - Compare against baseline images
   - Detect visual changes
3. Use Playwright with visual comparison
4. Add assertions for:
   - No unexpected visual changes
   - Layout consistency
5. Run tests and verify pass rate
6. Update baseline images for intentional changes

**Expected Outcome**: Visual regression baseline and detection system.

---

## Prompt 18: Create Test Execution Pipeline

**Objective**: Create a CI/CD pipeline to run tests automatically.

**Context**: Ensure tests run on every PR and deployment.

**Steps**:
1. Update `.github/workflows/e2e-tests.yml`
2. Configure pipeline stages:
   - Stage 1: Schema validation
   - Stage 2: Pre-flight checks
   - Stage 3: Seed data
   - Stage 4: P0 tests (smoke)
   - Stage 5: P1 tests (full)
   - Stage 6: P2 tests (optional)
3. Add environment configuration
4. Add test result reporting
5. Add failure notifications
6. Test pipeline with a PR
7. Verify all stages run correctly

**Expected Outcome**: Automated CI/CD pipeline that runs all E2E tests on every PR.

---

## Summary

**Total Prompts**: 18  
**Estimated Completion Time**: 3-4 days  
**Order of Execution**: 
1. Prompts 1-5 (Infrastructure)
2. Prompts 6-12 (Test Implementation)
3. Prompts 13-17 (Specialized Tests)
4. Prompt 18 (CI/CD Pipeline)

**Success Criteria**:
- All P0 tests passing
- 80%+ P1 tests passing
- 60%+ P2 tests passing
- CI/CD pipeline running successfully
- Test execution time < 30 minutes

**Next Steps**:
1. Execute prompts in order
2. Document any blockers
3. Adjust timeline as needed
4. Maintain test suite health
