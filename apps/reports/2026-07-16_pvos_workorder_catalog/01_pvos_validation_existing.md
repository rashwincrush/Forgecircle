# Section 01 — PVOS Validation Sprint: Existing 21 Modules

## 24 Work Orders to move all existing modules from current Readiness → Demo Ready / Pilot Ready

### 001 — Verify + QA + Security: Groups & Communities (FC-MOD-11)
- **Task ID:** TASK-FC-20260716-001
- **Priority:** P1
- **Layers:** L_DATABASE, L_SECURITY, L_BACKEND, L_QA, L_FRONTEND
- **Engines:** ForgeBuild, ForgeQA
- **Councils:** SecurityComplianceCouncil, QAEvidenceCouncil
- **Matrix:** MATRIX-03, MATRIX-12
- **Persona Policy:** Canonical only
- **Objective:** Move FC-MOD-11 from Development → Demo Ready by completing verification, QA, and security audit.
- **DB Objects:** groups, group_members, group_posts, group_post_comments, group_events
- **RPCs:** create_group, join_group, leave_group, post_to_group
- **Endpoints:** /api/groups, /api/groups/:id/members
- **Frontend:** GroupsPage, GroupDetail, GroupMembers, CreateGroupModal
- **Routes:** /groups, /groups/:id, /groups/create
- **Allowed Scope:** FC-MOD-11 only — all group tables, components, routes, hooks, tests
- **Forbidden Scope:** No changes to other modules, no schema changes without migration workflow
- **Acceptance Criteria:** Verification=Live DB Verified, QA=Passed, Security=Pass, Readiness=Demo Ready
- **Required Evidence:** RLS policy audit output, test results, security scan, live DB query evidence

### 002 — Verify + QA + Security: Mentorship (FC-MOD-12)
- **Task ID:** TASK-FC-20260716-002
- **Priority:** P1
- **Layers:** L_DATABASE, L_SECURITY, L_BACKEND, L_QA, L_FRONTEND
- **Engines:** ForgeBuild, ForgeQA
- **Councils:** SecurityComplianceCouncil, QAEvidenceCouncil
- **Matrix:** MATRIX-03, MATRIX-12
- **Persona Policy:** Canonical only
- **Objective:** Move FC-MOD-12 from Development → Demo Ready.
- **DB Objects:** mentorship_requests, mentorship_relationships, mentorship_sessions, mentorship_feedback, mentor_calendar_auth
- **RPCs:** request_mentor, accept_mentorship, schedule_session, submit_feedback
- **Edge Functions:** google-calendar-integration
- **Endpoints:** /api/mentorship/requests, /api/mentorship/sessions
- **Frontend:** MentorshipPage, MentorList, MentorProfile, SessionScheduler, FeedbackForm
- **Routes:** /mentorship, /mentorship/mentors, /mentorship/sessions, /mentorship/requests
- **Allowed Scope:** FC-MOD-12 only
- **Forbidden Scope:** No changes to other modules
- **Acceptance Criteria:** Verification=Live DB Verified, QA=Passed, Security=Pass, Readiness=Demo Ready
- **Required Evidence:** RLS audit, rate limit verification, calendar auth flow test, test results

### 003 — Verify + QA + Security: Messaging (FC-MOD-13)
- **Task ID:** TASK-FC-20260716-003
- **Priority:** P1
- **Layers:** L_DATABASE, L_SECURITY, L_BACKEND, L_QA, L_FRONTEND
- **Engines:** ForgeBuild, ForgeQA
- **Councils:** SecurityComplianceCouncil, QAEvidenceCouncil
- **Matrix:** MATRIX-03, MATRIX-12
- **Persona Policy:** Canonical only
- **Objective:** Move FC-MOD-13 from Development → Demo Ready.
- **DB Objects:** conversations, conversation_participants, messages, message_attachments, message_read_receipts
- **RPCs:** send_message, create_conversation, mark_read
- **Endpoints:** /api/messages, /api/conversations
- **Frontend:** MessagingPage, ConversationList, MessageThread, MessageInput, AttachmentUpload
- **Routes:** /messages, /messages/:conversationId
- **Allowed Scope:** FC-MOD-13 only
- **Forbidden Scope:** No changes to notifications module
- **Acceptance Criteria:** Verification=Live DB Verified, QA=Passed, Security=Pass, Readiness=Demo Ready
- **Required Evidence:** RLS audit, realtime subscription test, attachment upload test, test results

### 004 — Verify + QA + Security: News & Articles (FC-MOD-14)
- **Task ID:** TASK-FC-20260716-004
- **Priority:** P2
- **Layers:** L_DATABASE, L_SECURITY, L_BACKEND, L_QA, L_FRONTEND
- **Engines:** ForgeBuild, ForgeQA
- **Councils:** QAEvidenceCouncil
- **Matrix:** MATRIX-03, MATRIX-12
- **Persona Policy:** Canonical only
- **Objective:** Move FC-MOD-14 from Development → Demo Ready.
- **DB Objects:** news_articles, article_categories, article_tags, article_comments
- **RPCs:** create_article, publish_article, comment_on_article
- **Endpoints:** /api/news, /api/news/:id
- **Frontend:** NewsPage, ArticleList, ArticleDetail, ArticleEditor, CommentSection
- **Routes:** /news, /news/:id, /news/create, /news/edit/:id
- **Allowed Scope:** FC-MOD-14 only
- **Forbidden Scope:** No changes to other modules
- **Acceptance Criteria:** Verification=Live DB Verified, QA=Passed, Security=Pass, Readiness=Demo Ready
- **Required Evidence:** RLS audit, content moderation flow test, test results

### 005 — Verify + QA + Security: Alumni Giving (FC-MOD-16)
- **Task ID:** TASK-FC-20260716-005
- **Priority:** P1
- **Layers:** L_DATABASE, L_SECURITY, L_BACKEND, L_QA, L_FRONTEND
- **Engines:** ForgeBuild, ForgeQA
- **Councils:** SecurityComplianceCouncil, QAEvidenceCouncil
- **Matrix:** MATRIX-03, MATRIX-12
- **Persona Policy:** Canonical only
- **Objective:** Move FC-MOD-16 from Development → Demo Ready.
- **DB Objects:** giving_campaigns, contributions, contribution_transactions, giving_leaderboard, payment_rate_limits
- **RPCs:** create_campaign, make_contribution, get_leaderboard
- **Endpoints:** /api/giving, /api/giving/campaigns, /api/giving/contribute
- **Frontend:** GivingPage, CampaignList, CampaignDetail, ContributionForm, Leaderboard
- **Routes:** /alumni-giving, /alumni-giving/campaigns/:id, /alumni-giving/contribute
- **Allowed Scope:** FC-MOD-16 only
- **Forbidden Scope:** No changes to payment gateway or events module
- **Acceptance Criteria:** Verification=Live DB Verified, QA=Passed, Security=Pass, Readiness=Demo Ready
- **Required Evidence:** RLS audit, payment rate limit test, contribution flow test, test results

### 006 — Verify + QA + Security: Placement Drives (FC-MOD-17)
- **Task ID:** TASK-FC-20260716-006
- **Priority:** P0
- **Layers:** L_DATABASE, L_SECURITY, L_BACKEND, L_QA, L_FRONTEND
- **Engines:** ForgeBuild, ForgeQA
- **Councils:** SecurityComplianceCouncil, QAEvidenceCouncil, ClaimSafetyCouncil
- **Matrix:** MATRIX-03, MATRIX-12
- **Persona Policy:** Canonical only
- **Objective:** Move FC-MOD-17 from Development → Demo Ready. This is the largest module (28 routes, 14 RPCs).
- **DB Objects:** placement_drives, drive_eligibility, drive_applications, offer_letters, placement_stats, student_placement_profiles
- **RPCs:** get_eligible_students_for_drive, create_drive, apply_to_drive, submit_offer, get_placement_stats
- **Endpoints:** /api/placement/drives, /api/placement/applications, /api/placement/offers
- **Frontend:** PlacementPage, DriveList, DriveDetail, ApplicationList, OfferForm, PlacementStats, EligibilityChecker
- **Routes:** /placement, /placement/drives, /placement/drives/:id, /placement/applications, /placement/offers, /placement/stats
- **Allowed Scope:** FC-MOD-17 only
- **Forbidden Scope:** No changes to jobs module or admin console
- **Acceptance Criteria:** Verification=Live DB Verified, QA=Passed, Security=Pass, Readiness=Demo Ready
- **Required Evidence:** RLS audit (officer vs student access), eligibility logic test, offer verification test, 28 route coverage test

### 007 — Verify + QA + Security: Outcome Evidence (FC-MOD-18)
- **Task ID:** TASK-FC-20260716-007
- **Priority:** P1
- **Layers:** L_DATABASE, L_SECURITY, L_BACKEND, L_QA, L_FRONTEND
- **Engines:** ForgeBuild, ForgeQA
- **Councils:** QAEvidenceCouncil, ClaimSafetyCouncil
- **Matrix:** MATRIX-03, MATRIX-12
- **Persona Policy:** Canonical only
- **Objective:** Move FC-MOD-18 from Development → Demo Ready.
- **DB Objects:** outcome_evidence, evidence_files, evidence_verification, outcome_metrics
- **RPCs:** submit_evidence, verify_evidence, get_outcome_metrics
- **Endpoints:** /api/outcomes, /api/outcomes/evidence
- **Frontend:** OutcomePage, EvidenceList, EvidenceDetail, EvidenceSubmission, MetricsDashboard
- **Routes:** /outcomes, /outcomes/evidence, /outcomes/metrics
- **Allowed Scope:** FC-MOD-18 only
- **Forbidden Scope:** No changes to placement module
- **Acceptance Criteria:** Verification=Live DB Verified, QA=Passed, Security=Pass, Readiness=Demo Ready
- **Required Evidence:** RLS audit, evidence chain-of-custody test, verification workflow test

### 008 — Verify + QA + Security: Support & Help (FC-MOD-19)
- **Task ID:** TASK-FC-20260716-008
- **Priority:** P2
- **Layers:** L_DATABASE, L_SECURITY, L_BACKEND, L_QA, L_FRONTEND
- **Engines:** ForgeBuild, ForgeQA
- **Councils:** QAEvidenceCouncil
- **Matrix:** MATRIX-12
- **Persona Policy:** Canonical only
- **Objective:** Move FC-MOD-19 from Development → Demo Ready.
- **DB Objects:** support_tickets, ticket_messages, ticket_categories, faq_articles
- **RPCs:** create_ticket, reply_to_ticket, resolve_ticket
- **Endpoints:** /api/support, /api/support/tickets
- **Frontend:** SupportPage, TicketList, TicketDetail, TicketForm, FAQSection
- **Routes:** /support, /support/tickets, /support/tickets/:id, /support/faq
- **Allowed Scope:** FC-MOD-19 only
- **Forbidden Scope:** No changes to other modules
- **Acceptance Criteria:** Verification=Live DB Verified, QA=Passed, Security=Pass, Readiness=Demo Ready
- **Required Evidence:** RLS audit, ticket lifecycle test, test results

### 009 — Verify + QA + Security: Privacy Center (FC-MOD-20)
- **Task ID:** TASK-FC-20260716-009
- **Priority:** P0
- **Layers:** L_DATABASE, L_SECURITY, L_BACKEND, L_QA, L_FRONTEND, L_UIUX_PRODUCT
- **Engines:** ForgeBuild, ForgeQA
- **Councils:** SecurityComplianceCouncil, QAEvidenceCouncil, ClaimSafetyCouncil
- **Matrix:** MATRIX-03, MATRIX-12
- **Persona Policy:** Canonical only
- **Objective:** Move FC-MOD-20 from Development → Demo Ready. Privacy/DPDP is critical for EdTech.
- **DB Objects:** privacy_consents, data_subject_requests, dsr_exports, data_retention_policies, privacy_settings, breach_log, consent_history, data_categories, retention_schedule
- **RPCs:** submit_dsr, process_dsr, export_data, delete_data, update_consent
- **Endpoints:** /api/privacy/dsr, /api/privacy/consent, /api/privacy/export
- **Frontend:** PrivacyCenter, ConsentManager, DSRForm, DataExport, RetentionPolicy
- **Routes:** /privacy, /privacy/consent, /privacy/dsr, /privacy/export
- **Allowed Scope:** FC-MOD-20 only
- **Forbidden Scope:** No changes to auth or profile modules
- **Acceptance Criteria:** Verification=Live DB Verified, QA=Passed, Security=Pass, Readiness=Demo Ready
- **Required Evidence:** RLS audit, DSR workflow test (export + deletion), consent flow test, DPDP compliance checklist

### 010 — Verify + QA + Security: Feature Flag System (FC-MOD-22)
- **Task ID:** TASK-FC-20260716-010
- **Priority:** P2
- **Layers:** L_DATABASE, L_SECURITY, L_BACKEND, L_QA, L_FRONTEND
- **Engines:** ForgeBuild, ForgeQA
- **Councils:** QAEvidenceCouncil
- **Matrix:** MATRIX-12
- **Persona Policy:** Canonical only
- **Objective:** Move FC-MOD-22 from Development → Demo Ready.
- **DB Objects:** feature_flags, tenant_feature_flags, feature_dependencies, feature_access_log
- **RPCs:** require_feature_flag, get_feature_flags, update_feature_flag
- **Endpoints:** /api/features, /api/features/:id/toggle
- **Frontend:** FeatureFlagsPage, FlagList, FlagEditor, DependencyGraph
- **Routes:** /admin/features, /admin/features/:id
- **Allowed Scope:** FC-MOD-22 only
- **Forbidden Scope:** No changes to other modules
- **Acceptance Criteria:** Verification=Live DB Verified, QA=Passed, Security=Pass, Readiness=Demo Ready
- **Required Evidence:** RLS audit, flag toggle test, dependency check test, useFeatureDependencies hook test

### 011 — Verify + QA + Security: Company Management (FC-MOD-23)
- **Task ID:** TASK-FC-20260716-011
- **Priority:** P2
- **Layers:** L_DATABASE, L_SECURITY, L_BACKEND, L_QA, L_FRONTEND
- **Engines:** ForgeBuild, ForgeQA
- **Councils:** QAEvidenceCouncil
- **Matrix:** MATRIX-12
- **Persona Policy:** Canonical only
- **Objective:** Move FC-MOD-23 from Development → Demo Ready.
- **DB Objects:** companies, company_employees, company_profiles, ensure_employer_company
- **RPCs:** ensure_employer_company, update_company_profile, get_company_employees
- **Endpoints:** /api/companies, /api/companies/:id
- **Frontend:** CompanyPage, CompanyList, CompanyDetail, CompanyEditor
- **Routes:** /companies, /companies/:id, /companies/edit/:id
- **Allowed Scope:** FC-MOD-23 only
- **Forbidden Scope:** No changes to jobs or placement modules
- **Acceptance Criteria:** Verification=Live DB Verified, QA=Passed, Security=Pass, Readiness=Demo Ready
- **Required Evidence:** RLS audit, company guard RPC test, test results

### 012 — Verify + QA + Security: Connections (FC-MOD-24)
- **Task ID:** TASK-FC-20260716-012
- **Priority:** P2
- **Layers:** L_DATABASE, L_SECURITY, L_BACKEND, L_QA, L_FRONTEND
- **Engines:** ForgeBuild, ForgeQA
- **Councils:** QAEvidenceCouncil
- **Matrix:** MATRIX-12
- **Persona Policy:** Canonical only
- **Objective:** Move FC-MOD-24 from Development → Demo Ready.
- **DB Objects:** connections, connection_requests, connection_history
- **RPCs:** send_connection_request, accept_connection, remove_connection
- **Endpoints:** /api/connections, /api/connections/requests
- **Frontend:** ConnectionsPage, ConnectionList, ConnectionRequests, PeopleYouMayKnow
- **Routes:** /connections, /connections/requests
- **Allowed Scope:** FC-MOD-24 only
- **Forbidden Scope:** No changes to messaging or directory modules
- **Acceptance Criteria:** Verification=Live DB Verified, QA=Passed, Security=Pass, Readiness=Demo Ready
- **Required Evidence:** RLS audit, connection lifecycle test, test results

### 013 — Verify + QA + Security: Landing Page (FC-MOD-26)
- **Task ID:** TASK-FC-20260716-013
- **Priority:** P3
- **Layers:** L_FRONTEND, L_QA, L_UIUX_PRODUCT, L_DEVOPS
- **Engines:** ForgeBuild, ForgeQA
- **Councils:** QAEvidenceCouncil
- **Matrix:** MATRIX-12
- **Persona Policy:** Canonical only
- **Objective:** Move FC-MOD-26 from Development → Demo Ready.
- **DB Objects:** (none — static/Next.js)
- **Endpoints:** / (landing page), /login, /register
- **Frontend:** Next.js 16 landing page, Hero, Features, FAQ, Footer, Login, Register
- **Routes:** /, /login, /register
- **Allowed Scope:** apps/landing only
- **Forbidden Scope:** No changes to web app
- **Acceptance Criteria:** Verification=Code Verified, QA=Passed, Security=Pass, Readiness=Demo Ready
- **Required Evidence:** Build output, Lighthouse score, SEO check, responsive test

### 014 — Complete QA + Security: Profile (FC-MOD-07)
- **Task ID:** TASK-FC-20260716-014
- **Priority:** P1
- **Layers:** L_DATABASE, L_SECURITY, L_QA, L_FRONTEND
- **Engines:** ForgeQA
- **Councils:** SecurityComplianceCouncil, QAEvidenceCouncil
- **Matrix:** MATRIX-03, MATRIX-12
- **Persona Policy:** Canonical only
- **Objective:** Move FC-MOD-07 from Validation → Demo Ready by completing QA and security.
- **DB Objects:** profiles, profile_education, profile_experience, profile_skills, privacy_settings
- **RPCs:** admin_update_profile_approval, get_profile_contact_details
- **Endpoints:** /api/profiles, /api/profiles/:id
- **Frontend:** ProfilePage, ProfileEditor, EducationSection, ExperienceSection, SkillsSection
- **Routes:** /profile, /profile/edit, /profile/:id
- **Allowed Scope:** FC-MOD-07 only
- **Forbidden Scope:** No changes to directory module
- **Acceptance Criteria:** QA=Passed, Security=Pass, Readiness=Demo Ready
- **Required Evidence:** QA test results, security scan, profile approval flow test

### 015 — Complete QA: Events (FC-MOD-10)
- **Task ID:** TASK-FC-20260716-015
- **Priority:** P1
- **Layers:** L_QA, L_FRONTEND, L_BACKEND
- **Engines:** ForgeQA
- **Councils:** QAEvidenceCouncil
- **Matrix:** MATRIX-03, MATRIX-12
- **Persona Policy:** Canonical only
- **Objective:** Move FC-MOD-10 from Validation → Demo Ready by completing QA.
- **DB Objects:** events, event_registrations, event_attendance, event_payment_records, event_feedback
- **RPCs:** get_event_payment_info, submit_event_payment
- **Endpoints:** /api/events, /api/events/:id/register
- **Frontend:** EventsPage, EventList, EventDetail, RegistrationForm, PaymentForm
- **Routes:** /events, /events/:id, /events/create
- **Allowed Scope:** FC-MOD-10 only
- **Forbidden Scope:** No changes to payment gateway
- **Acceptance Criteria:** QA=Passed, Readiness=Demo Ready
- **Required Evidence:** Payment lifecycle test, RSVP flow test, test results

### 016 — Complete QA: Notifications (FC-MOD-15)
- **Task ID:** TASK-FC-20260716-016
- **Priority:** P1
- **Layers:** L_QA, L_BACKEND
- **Engines:** ForgeQA
- **Councils:** QAEvidenceCouncil
- **Matrix:** MATRIX-12
- **Persona Policy:** Canonical only
- **Objective:** Move FC-MOD-15 from Validation → Demo Ready by completing QA.
- **DB Objects:** notifications, notification_preferences, notification_templates
- **RPCs:** notify_user
- **Endpoints:** /api/notifications
- **Frontend:** NotificationsPage, NotificationList, NotificationSettings
- **Routes:** /notifications, /notifications/settings
- **Allowed Scope:** FC-MOD-15 only
- **Forbidden Scope:** No changes to messaging module
- **Acceptance Criteria:** QA=Passed, Readiness=Demo Ready
- **Required Evidence:** 65 notification type test, RLS policy test, delivery test

### 017 — Pilot Ready: Authentication & Session (FC-MOD-06)
- **Task ID:** TASK-FC-20260716-017
- **Priority:** P1
- **Layers:** L_SECURITY, L_QA, L_DEVOPS, L_FOUNDER
- **Engines:** ForgeQA
- **Councils:** SecurityComplianceCouncil, QAEvidenceCouncil
- **Matrix:** MATRIX-03, MATRIX-12
- **Persona Policy:** Canonical only
- **Objective:** Move FC-MOD-06 from Demo Ready → Pilot Ready. Prepare for real institution pilot.
- **DB Objects:** auth.users, profiles, sessions
- **Endpoints:** /auth/callback, /auth/login, /auth/register
- **Allowed Scope:** FC-MOD-06 only
- **Forbidden Scope:** No auth provider changes without founder approval
- **Acceptance Criteria:** Pilot deployment checklist complete, SSO readiness assessed, session management tested at scale
- **Required Evidence:** Auth flow test for all 6 roles, session timeout test, brute force protection test

### 018 — Pilot Ready: Alumni Directory (FC-MOD-08)
- **Task ID:** TASK-FC-20260716-018
- **Priority:** P1
- **Layers:** L_SECURITY, L_QA, L_DATABASE, L_FOUNDER
- **Engines:** ForgeQA
- **Councils:** SecurityComplianceCouncil, QAEvidenceCouncil
- **Matrix:** MATRIX-03, MATRIX-12
- **Persona Policy:** Canonical only
- **Objective:** Move FC-MOD-08 from Demo Ready → Pilot Ready.
- **DB Objects:** directory_profiles_base, directory_audit_logs, directory_bookmarks
- **RPCs:** get_profile_contact_details
- **Endpoints:** /api/directory, /api/directory/:id
- **Allowed Scope:** FC-MOD-08 only
- **Forbidden Scope:** No changes to profile module
- **Acceptance Criteria:** Pilot checklist complete, PII protection verified, search performance tested
- **Required Evidence:** Directory search performance test, PII redaction audit, bookmark flow test

### 019 — Pilot Ready: Jobs & Career Portal (FC-MOD-09)
- **Task ID:** TASK-FC-20260716-019
- **Priority:** P1
- **Layers:** L_SECURITY, L_QA, L_FOUNDER
- **Engines:** ForgeQA
- **Councils:** SecurityComplianceCouncil, QAEvidenceCouncil
- **Matrix:** MATRIX-03, MATRIX-12
- **Persona Policy:** Canonical only
- **Objective:** Move FC-MOD-09 from Demo Ready → Pilot Ready.
- **DB Objects:** jobs, job_applications, job_categories, alumni_referrals
- **RPCs:** post_job, apply_to_job, submit_referral
- **Endpoints:** /api/jobs, /api/jobs/:id/applications
- **Allowed Scope:** FC-MOD-09 only
- **Forbidden Scope:** No changes to placement module
- **Acceptance Criteria:** Security=Pass, pilot checklist complete
- **Required Evidence:** Security audit, job posting flow test, application flow test, referral test

### 020 — Pilot Ready: Admin Console (FC-MOD-21)
- **Task ID:** TASK-FC-20260716-020
- **Priority:** P1
- **Layers:** L_SECURITY, L_QA, L_FOUNDER
- **Engines:** ForgeQA
- **Councils:** SecurityComplianceCouncil, QAEvidenceCouncil
- **Matrix:** MATRIX-03, MATRIX-12
- **Persona Policy:** Canonical only
- **Objective:** Move FC-MOD-21 from Demo Ready → Pilot Ready.
- **DB Objects:** admin_actions, admin_analytics_audit_log, admin_deletion_audit_log, admin_impersonation_sessions
- **RPCs:** admin_update_profile_approval, admin_invite_user
- **Endpoints:** /api/admin/*
- **Allowed Scope:** FC-MOD-21 only
- **Forbidden Scope:** No changes to other modules
- **Acceptance Criteria:** Security=Pass, pilot checklist complete
- **Required Evidence:** Admin action audit test, impersonation test, user management flow test

### 021 — Pilot Ready: Founder Cockpit (FC-MOD-25)
- **Task ID:** TASK-FC-20260716-021
- **Priority:** P2
- **Layers:** L_SECURITY, L_QA, L_FOUNDER
- **Engines:** ForgeQA
- **Councils:** QAEvidenceCouncil
- **Matrix:** MATRIX-12
- **Persona Policy:** Canonical only
- **Objective:** Move FC-MOD-25 from Demo Ready → Pilot Ready.
- **Allowed Scope:** FC-MOD-25 only
- **Acceptance Criteria:** Security=Pass, pilot checklist complete
- **Required Evidence:** Cockpit access test, dashboard data accuracy test

### 022 — E2E Test Suite: All 21 Modules
- **Task ID:** TASK-FC-20260716-022
- **Priority:** P0
- **Layers:** L_QA, L_DEVOPS, L_FRONTEND, L_BACKEND
- **Engines:** ForgeQA
- **Councils:** QAEvidenceCouncil
- **Matrix:** MATRIX-12
- **Persona Policy:** Canonical only
- **Objective:** Write and pass E2E tests for all 21 modules. Currently 0/21 have E2E ✅.
- **DB Objects:** (test fixtures only)
- **Endpoints:** (all module endpoints under test)
- **Frontend:** Playwright E2E specs for all critical journeys
- **Allowed Scope:** tests/e2e/ directory only
- **Forbidden Scope:** No production code changes unless fixing a test-discovered bug
- **Acceptance Criteria:** 21/21 modules have at least 1 passing E2E spec; CI gate green
- **Required Evidence:** Playwright run output, CI green screenshot, coverage report

### 023 — Accessibility Audit: All User-Facing Screens
- **Task ID:** TASK-FC-20260716-023
- **Priority:** P1
- **Layers:** L_UIUX_PRODUCT, L_QA, L_FRONTEND
- **Engines:** ForgeQA
- **Councils:** QAEvidenceCouncil
- **Matrix:** MATRIX-03, MATRIX-12
- **Persona Policy:** Canonical only
- **Objective:** WCAG 2.1 AA audit of all user-facing screens. Currently 0 modules assessed.
- **Allowed Scope:** All frontend components and pages
- **Forbidden Scope:** No backend changes
- **Acceptance Criteria:** WCAG 2.1 AA compliance verified for all screens; axe-core scan passes
- **Required Evidence:** axe-core scan results, keyboard navigation test, screen reader test, contrast ratio report

### 024 — Performance Audit: All Modules
- **Task ID:** TASK-FC-20260716-024
- **Priority:** P2
- **Layers:** L_QA, L_BACKEND, L_FRONTEND, L_DEVOPS
- **Engines:** ForgeQA
- **Councils:** QAEvidenceCouncil, TechnicalAuditCouncil
- **Matrix:** MATRIX-12
- **Persona Policy:** Canonical only
- **Objective:** Performance audit: query optimization, bundle size, cold starts, realtime load.
- **Allowed Scope:** All modules — read-only audit
- **Forbidden Scope:** No production changes without separate work order
- **Acceptance Criteria:** No N+1 queries found, bundle < 500KB gzipped, edge functions < 3s cold start
- **Required Evidence:** Query analysis report, bundle analysis, edge function timing report, Lighthouse score
