#!/usr/bin/env python3
import os
base = "/Users/ashwin/.windsurf/worktrees/Alumni Standalone/Alumni Standalone-74727f50"

def write_file(path, content):
    full = os.path.join(base, path)
    with open(full, 'w', encoding='utf-8') as f:
        f.write(content)
    print(f"Wrote: {full}")

# APP_AUDIT_03 content
content_03 = """# APP_AUDIT_03_ROLE_PERSONA_WORKFLOW_MATRIX.md
**Generated:** 2026-06-07 | **Branch:** audit/existing-feature-db-gap-fixes-2025-06-07 | **Commit:** d7b1881
**Sources:** AuthContext.js, App.js, RLS policies, E2E fixtures, roles enum, profiles table, Navigation.js, Header.js, ProtectedRoute.js

## ROLE DISCOVERY
Canonical roles: student, alumni, employer, admin, super_admin
Implicit states: pending, rejected, blocked, incomplete_profile, alumni_mentor, student_mentee, event_organizer, group_owner/moderator, job_poster, ai_matching_user

## PERSONA WORKFLOW MATRIX

### Persona: Unauthenticated Visitor
- Can register? YES
- Needs approval? N/A
- Default landing: N/A
- Can see: Landing, Login, Register, Forgot Password, Terms, Privacy, Help, Contact, About
- Cannot see: All authenticated routes
- First action: Register or login
- Core workflows: Register -> complete profile -> pending approval
- Tests: auth.spec.ts, registration.spec.ts
- Status: CERTIFIED_100

### Persona: Registering User
- Can register? YES
- Needs approval? YES
- Default landing: /complete-profile -> /pending-approval
- Can see: Registration form, role selection, profile completion, pending page
- Cannot see: Dashboard, directory, jobs, mentorship, groups, messages, admin
- First action: Complete profile with required fields
- Core workflows: Register -> select role -> fill profile -> submit -> wait
- Tests: registration.spec.ts, ashstu-registration-approval.spec.ts, profile.spec.ts
- Status: CERTIFIED_100

### Persona: Pending User
- Can register? Already registered
- Needs approval? YES
- Default landing: /pending-approval (forced redirect)
- Can see: Pending page, public jobs/events/directory read-only
- Cannot see: Cannot apply, post, message, join groups, request mentorship, admin
- First action: Wait for admin approval; refresh status
- Core workflows: Login -> /pending-approval -> refresh -> (approved) dashboard
- Tests: ashstu-approval-workflow.spec.ts, rbac_tests.spec.ts
- Status: CERTIFIED_100

### Persona: Approved Student
- Can register? Already registered
- Needs approval? NO
- Default landing: /dashboard (StudentDashboard)
- Can see: Dashboard, Directory, Jobs (browse+apply), Events, Groups, Messages, Mentorship (find), Profile
- Cannot see: Admin pages, job posting, company management, mentor onboarding
- Tests: student-dashboard.spec.ts, job_application_lifecycle.spec.ts, mentorship.spec.ts
- Status: CERTIFIED_100

### Persona: Approved Alumni
- Can register? Already registered
- Needs approval? NO
- Default landing: /dashboard (AlumniDashboard)
- Can see: All student features + job posting, mentorship (become mentor), offer letters
- Cannot see: Admin pages, super_admin governance
- Tests: alumni-dashboard.spec.ts, job_posting.spec.ts, mentorship.spec.ts
- Status: CERTIFIED_100

### Persona: Alumni as Mentor
- Can register? Already registered as alumni
- Needs approval? YES - mentor status requires separate admin approval
- Default landing: /dashboard -> /mentorship
- Can see: All alumni features + mentorship management, requests-to-me, schedule, calendar
- Tests: mentorship.spec.ts, admin-mentor-approvals.spec.ts
- Status: CERTIFIED_100

### Persona: Student as Mentee
- Can register? Already registered as student
- Needs approval? NO
- Default landing: /dashboard -> /mentorship/find
- Can see: All student features + mentorship find, my-requests
- Tests: mentorship.spec.ts
- Status: CERTIFIED_100

### Persona: Employer
- Can register? YES
- Needs approval? YES
- Default landing: /dashboard (EmployerDashboard)
- Can see: Dashboard, Jobs (browse+post+manage), Events, Messages, Company Profile
- Cannot see: Directory, Groups, Mentorship, Admin
- Tests: employer-workflow.spec.ts, job_application_lifecycle.spec.ts
- Status: CERTIFIED_100

### Persona: Admin
- Can register? NO
- Needs approval? NO
- Default landing: /admin/users or /dashboard
- Can see: All user features + Admin Settings, User Management, Content Approval, Analytics, Email Templates, Activity Logs, Event Moderation, Mentor Approvals
- Cannot see: Super_admin-only impersonation logs
- Tests: admin-approval-workflow.spec.ts, admin-dashboard.spec.ts, rbac_tests.spec.ts
- Status: CERTIFIED_100

### Persona: Super Admin
- Can register? NO
- Needs approval? NO
- Default landing: /admin/users or /dashboard
- Can see: All admin features + impersonation, full governance, manage other admins
- Tests: test-super-admin-approval.spec.ts, rbac_tests.spec.ts
- Status: CERTIFIED_100

### Persona: Rejected User
- Can register? Already registered
- Needs approval? YES - explicitly rejected
- Default landing: /rejection (forced redirect)
- Can see: Rejection page with reason
- Cannot see: Everything else
- Tests: create_rejected_user.spec.ts, rbac_tests.spec.ts
- Gaps: No self-service re-application flow
- Status: FUNCTIONALLY_COMPLETE_MINOR_RISK

### Persona: Blocked / Suspended User
- Can register? Already registered
- Needs approval? N/A
- Default landing: BlockedUserBanner shown
- Can see: Limited read-only dashboard, block reason banner
- Cannot see: Cannot mutate anything
- Tests: rbac_tests.spec.ts, rls_tests.spec.ts
- Status: CERTIFIED_100

### Persona: Incomplete Profile User
- Can register? Already registered
- Needs approval? Cannot be approved until complete
- Default landing: /complete-profile
- Can see: Profile completion form
- Tests: profile.spec.ts, registration.spec.ts
- Gaps: Gate may not be enforced on all routes consistently
- Status: FUNCTIONALLY_COMPLETE_MINOR_RISK

### Persona: Event Organizer
- Can register? Inherits from base role
- Needs approval? NO
- Can see: Event creation, edit, my registrations, feedback, attendee list
- Tests: events.spec.ts
- Gaps: Google Calendar integration may need config
- Status: FUNCTIONALLY_COMPLETE_MINOR_RISK

### Persona: Group Owner / Moderator
- Can register? Inherits from base role
- Needs approval? NO
- Can see: Group creation, management, member moderation, pending requests
- Tests: groups.spec.ts
- Status: CERTIFIED_100

### Persona: Job Poster
- Can register? Inherits from alumni or employer
- Needs approval? NO (base role already approved)
- Can see: Job posting wizard, management, applications, offer letters
- Tests: job_posting.spec.ts, job_application_lifecycle.spec.ts
- Status: CERTIFIED_100

### Persona: AI-Assisted Matching User
- Can register? Inherits from any approved role
- Needs approval? NO
- Can see: Profile Genie, Job Fit Score, AI job post assistant, weekly digest
- Tests: ai-features-audit.spec.ts
- Gaps: GROQ_API_KEY not configured; 3 edge functions not deployed
- Status: CONFIGURATION_PENDING
"""
write_file("APP_AUDIT_03_ROLE_PERSONA_WORKFLOW_MATRIX.md", content_03)
