# Section 03 — New Features in Existing Modules: 30 Work Orders

### 045 — Profile: Add Institution-Specific Fields (FC-MOD-07-FEAT-01)
- **Task ID:** TASK-FC-20260716-045
- **Priority:** P1
- **Layers:** L_DATABASE, L_BACKEND, L_FRONTEND, L_QA
- **Engines:** ForgeBuild
- **Matrix:** MATRIX-03
- **Persona Policy:** Canonical only
- **Objective:** Add institution-specific profile fields powered by field registry.
- **DB Objects:** profile_custom_fields (links to field_registry)
- **RPCs:** get_custom_profile_fields, update_custom_field
- **Endpoints:** /api/profiles/:id/custom-fields
- **Frontend:** CustomFieldRenderer in ProfilePage
- **Allowed Scope:** Profile module + field registry integration
- **Acceptance Criteria:** Custom fields render on profile; data persists; field types validated
- **Required Evidence:** Custom field render test, data persistence test

### 046 — Profile: Add Higher Studies Tracking (FC-MOD-07-FEAT-02)
- **Task ID:** TASK-FC-20260716-046
- **Priority:** P0
- **Layers:** L_DATABASE, L_BACKEND, L_FRONTEND, L_QA
- **Engines:** ForgeBuild
- **Matrix:** MATRIX-03
- **Persona Policy:** Canonical only
- **Objective:** Track alumni who went for higher studies (critical for NIRF).
- **DB Objects:** higher_studies_records (alumni_id, institution, program, country, year, admission_type)
- **RPCs:** add_higher_studies, get_higher_studies_stats
- **Endpoints:** /api/profiles/:id/higher-studies, /api/outcomes/higher-studies
- **Frontend:** HigherStudiesSection in ProfilePage, HigherStudiesStats in OutcomePage
- **Allowed Scope:** New table + profile/outcome integration
- **Acceptance Criteria:** Higher studies data captured; stats available for NIRF export
- **Required Evidence:** Data entry test, NIRF export integration test

### 047 — Directory: Add Saved Searches (FC-MOD-08-FEAT-01)
- **Task ID:** TASK-FC-20260716-047
- **Priority:** P2
- **Layers:** L_DATABASE, L_FRONTEND, L_QA
- **Engines:** ForgeBuild
- **Matrix:** MATRIX-12
- **Persona Policy:** Canonical only
- **Objective:** Allow users to save directory search filters for reuse.
- **DB Objects:** saved_searches (user_id, name, filters JSON, created_at)
- **RPCs:** save_search, get_saved_searches, delete_saved_search
- **Endpoints:** /api/directory/saved-searches
- **Frontend:** SaveSearchButton, SavedSearchList, SavedSearchLoader
- **Allowed Scope:** Directory module only
- **Acceptance Criteria:** Searches saved and reloaded correctly; filters apply properly
- **Required Evidence:** Save/load test, filter application test

### 048 — Directory: Add Export to Excel (FC-MOD-08-FEAT-02)
- **Task ID:** TASK-FC-20260716-048
- **Priority:** P1
- **Layers:** L_BACKEND, L_FRONTEND, L_QA
- **Engines:** ForgeBuild
- **Matrix:** MATRIX-03
- **Persona Policy:** Canonical only
- **Objective:** Admin can export directory results to Excel (for NAAC evidence).
- **DB Objects:** (none — uses existing directory views)
- **RPCs:** export_directory_excel
- **Edge Functions:** directory-excel-exporter
- **Endpoints:** /api/directory/export
- **Frontend:** ExportButton in DirectoryPage
- **Allowed Scope:** Directory module + new edge function
- **Acceptance Criteria:** Excel export contains only authorized records; PII redacted based on privacy settings
- **Required Evidence:** Export test, PII redaction test, RLS compliance test

### 049 — Jobs: Add Education Matching (FC-MOD-09-FEAT-01)
- **Task ID:** TASK-FC-20260716-049
- **Priority:** P2
- **Layers:** L_BACKEND, L_FRONTEND, L_QA
- **Engines:** ForgeBuild
- **Matrix:** MATRIX-03
- **Persona Policy:** Canonical only
- **Objective:** Match jobs to alumni based on education qualifications. (Already partially implemented — verify and complete.)
- **DB Objects:** (uses existing education matching logic)
- **RPCs:** get_matched_jobs, get_education_match_score
- **Endpoints:** /api/jobs/matched
- **Frontend:** MatchedJobsList, MatchReasonBadges
- **Allowed Scope:** Jobs module only
- **Acceptance Criteria:** Education matching works for all degree types; match reasons displayed
- **Required Evidence:** Match test per degree type, UI test for match badges

### 050 — Jobs: Add Alumni Referral Enhancement (FC-MOD-09-FEAT-02)
- **Task ID:** TASK-FC-20260716-050
- **Priority:** P2
- **Layers:** L_BACKEND, L_FRONTEND, L_QA
- **Engines:** ForgeBuild
- **Matrix:** MATRIX-12
- **Persona Policy:** Canonical only
- **Objective:** Enhance alumni referral system with tracking and rewards. (P0 CLS fix already done — enhance.)
- **DB Objects:** referral_rewards (alumni_id, job_id, referred_user_id, reward_status)
- **RPCs:** track_referral_reward, get_referral_stats
- **Endpoints:** /api/jobs/referrals/rewards
- **Frontend:** ReferralTracker, ReferralRewardsPanel
- **Allowed Scope:** Jobs module + new referral rewards table
- **Acceptance Criteria:** Referral rewards tracked; stats available for admin
- **Required Evidence:** Referral tracking test, reward calculation test

### 051 — Events: Add Virtual Event Link (FC-MOD-10-FEAT-01)
- **Task ID:** TASK-FC-20260716-051
- **Priority:** P2
- **Layers:** L_DATABASE, L_FRONTEND, L_QA
- **Engines:** ForgeBuild
- **Matrix:** MATRIX-12
- **Persona Policy:** Canonical only
- **Objective:** Add virtual event support (Zoom/Meet/Teams links).
- **DB Objects:** ALTER events ADD virtual_event_url, virtual_platform, is_virtual
- **RPCs:** create_virtual_event, join_virtual_event
- **Endpoints:** /api/events/:id/virtual
- **Frontend:** VirtualEventLink, VirtualEventBadge
- **Allowed Scope:** Events module only
- **Acceptance Criteria:** Virtual events show join link; platform badge displayed
- **Required Evidence:** Virtual event test, link access test

### 052 — Events: Add Event Analytics (FC-MOD-10-FEAT-02)
- **Task ID:** TASK-FC-20260716-052
- **Priority:** P2
- **Layers:** L_BACKEND, L_FRONTEND, L_QA
- **Engines:** ForgeBuild
- **Matrix:** MATRIX-03
- **Persona Policy:** Canonical only
- **Objective:** Add event analytics: attendance rate, RSVP conversion, feedback scores.
- **DB Objects:** event_analytics (event_id, metric_type, metric_value)
- **RPCs:** get_event_analytics, get_event_funnel
- **Endpoints:** /api/events/:id/analytics
- **Frontend:** EventAnalyticsDashboard, AttendanceChart, FeedbackChart
- **Allowed Scope:** Events module only
- **Acceptance Criteria:** Analytics calculate correctly; charts render; data exportable
- **Required Evidence:** Analytics calculation test, chart render test

### 053 — Groups: Add Group Analytics (FC-MOD-11-FEAT-01)
- **Task ID:** TASK-FC-20260716-053
- **Priority:** P3
- **Layers:** L_BACKEND, L_FRONTEND, L_QA
- **Engines:** ForgeBuild
- **Matrix:** MATRIX-12
- **Persona Policy:** Canonical only
- **Objective:** Add group analytics: member growth, post engagement, active members.
- **DB Objects:** group_analytics (group_id, metric_type, metric_value, recorded_at)
- **RPCs:** get_group_analytics
- **Endpoints:** /api/groups/:id/analytics
- **Frontend:** GroupAnalyticsPanel, MemberGrowthChart
- **Allowed Scope:** Groups module only
- **Acceptance Criteria:** Analytics calculate correctly; charts render
- **Required Evidence:** Analytics test, chart render test

### 054 — Mentorship: Add AI-Powered Mentor Matching (FC-MOD-12-FEAT-01)
- **Task ID:** TASK-FC-20260716-054
- **Priority:** P1
- **Layers:** L_BACKEND, L_FRONTEND, L_QA
- **Engines:** ForgeBuild, ForgeAutomation
- **Matrix:** MATRIX-03, MATRIX-12
- **Persona Policy:** Canonical only
- **Objective:** AI-powered mentor matching based on skills, industry, career trajectory.
- **DB Objects:** mentor_matching_scores (mentee_id, mentor_id, score, match_factors)
- **RPCs:** get_mentor_matches, calculate_match_score
- **Edge Functions:** mentor-matcher (uses existing llmProxy)
- **Endpoints:** /api/mentorship/matches
- **Frontend:** MentorMatchList, MatchScoreBadge, MatchFactorsDisplay
- **Allowed Scope:** Mentorship module + new edge function
- **Acceptance Criteria:** AI matching produces relevant mentors; match factors are explainable
- **Required Evidence:** Match quality test, match factor explanation test

### 055 — Messaging: Add Group Chat (FC-MOD-13-FEAT-01)
- **Task ID:** TASK-FC-20260716-055
- **Priority:** P2
- **Layers:** L_DATABASE, L_BACKEND, L_FRONTEND, L_QA
- **Engines:** ForgeBuild
- **Matrix:** MATRIX-12
- **Persona Policy:** Canonical only
- **Objective:** Add group chat support (beyond 1:1 conversations).
- **DB Objects:** ALTER conversations ADD is_group_chat, group_name, group_avatar; conversation_participants add role
- **RPCs:** create_group_chat, add_participant, remove_participant
- **Endpoints:** /api/conversations/group
- **Frontend:** GroupChatHeader, ParticipantList, AddParticipantDialog
- **Allowed Scope:** Messaging module only
- **Acceptance Criteria:** Group chats work; participants can be added/removed; RLS enforces membership
- **Required Evidence:** Group chat test, participant management test, RLS test

### 056 — News: Add Rich Media Support (FC-MOD-14-FEAT-01)
- **Task ID:** TASK-FC-20260716-056
- **Priority:** P3
- **Layers:** L_FRONTEND, L_BACKEND, L_QA
- **Engines:** ForgeBuild
- **Matrix:** MATRIX-12
- **Persona Policy:** Canonical only
- **Objective:** Add video embed, image gallery, and document attachment support for news articles.
- **DB Objects:** article_media (article_id, media_type, media_url, caption, sort_order)
- **RPCs:** add_article_media, get_article_media
- **Endpoints:** /api/news/:id/media
- **Frontend:** MediaUploader, VideoEmbed, ImageGallery, DocumentViewer
- **Allowed Scope:** News module only
- **Acceptance Criteria:** Rich media displays correctly; uploads work; media ordered
- **Required Evidence:** Upload test, render test per media type

### 057 — Notifications: Add Push Notifications (FC-MOD-15-FEAT-01)
- **Task ID:** TASK-FC-20260716-057
- **Priority:** P1
- **Layers:** L_BACKEND, L_FRONTEND, L_QA, L_DEVOPS
- **Engines:** ForgeBuild
- **Matrix:** MATRIX-03, MATRIX-12
- **Persona Policy:** Canonical only
- **Objective:** Add web push notifications (FCM) for critical alerts.
- **DB Objects:** push_subscriptions (user_id, endpoint, keys, created_at)
- **RPCs:** subscribe_to_push, send_push_notification
- **Edge Functions:** push-sender
- **Endpoints:** /api/notifications/push/subscribe, /api/notifications/push/send
- **Frontend:** PushNotificationPrompt, PushSettings
- **Allowed Scope:** Notifications module + new edge function
- **Acceptance Criteria:** Push notifications deliver to subscribed devices; unsubscribe works
- **Required Evidence:** Push delivery test, subscribe/unsubscribe test

### 058 — Alumni Giving: Add Recurring Donations (FC-MOD-16-FEAT-01)
- **Task ID:** TASK-FC-20260716-058
- **Priority:** P2
- **Layers:** L_DATABASE, L_BACKEND, L_FRONTEND, L_QA
- **Engines:** ForgeBuild
- **Matrix:** MATRIX-12
- **Persona Policy:** Canonical only
- **Objective:** Add recurring donation support (monthly/quarterly/annual).
- **DB Objects:** recurring_donations (donor_id, campaign_id, amount, frequency, next_charge_date, status)
- **RPCs:** setup_recurring_donation, cancel_recurring_donation, process_recurring_charge
- **Edge Functions:** recurring-donation-processor (cron)
- **Endpoints:** /api/giving/recurring, /api/giving/recurring/:id
- **Frontend:** RecurringDonationForm, RecurringDonationManager
- **Allowed Scope:** Alumni Giving module + new edge function
- **Acceptance Criteria:** Recurring donations process on schedule; cancellation works; receipts generated
- **Required Evidence:** Recurring charge test, cancellation test, receipt test

### 059 — Placement: Add Bulk Offer Upload (FC-MOD-17-FEAT-01)
- **Task ID:** TASK-FC-20260716-059
- **Priority:** P1
- **Layers:** L_BACKEND, L_FRONTEND, L_QA
- **Engines:** ForgeBuild
- **Matrix:** MATRIX-03
- **Persona Policy:** Canonical only
- **Objective:** Placement officer can bulk upload offer letters via Excel.
- **DB Objects:** (uses import infrastructure from FC-MOD-31)
- **RPCs:** bulk_upload_offers, validate_offer_batch
- **Endpoints:** /api/placement/offers/bulk-upload
- **Frontend:** BulkOfferUploader, OfferValidationPreview
- **Allowed Scope:** Placement module + import infrastructure integration
- **Acceptance Criteria:** Bulk offers upload and validate; IPRS fields captured; duplicates detected
- **Required Evidence:** Bulk upload test, validation test, duplicate detection test

### 060 — Placement: Add Company-wise Placement Report (FC-MOD-17-FEAT-02)
- **Task ID:** TASK-FC-20260716-060
- **Priority:** P1
- **Layers:** L_BACKEND, L_FRONTEND, L_QA
- **Engines:** ForgeBuild
- **Matrix:** MATRIX-03
- **Persona Policy:** Canonical only
- **Objective:** Generate company-wise placement reports for admin/NAAC.
- **DB Objects:** (uses existing placement data)
- **RPCs:** get_company_wise_report, export_company_report
- **Endpoints:** /api/placement/reports/company-wise
- **Frontend:** CompanyWiseReport, CompanyReportChart
- **Allowed Scope:** Placement module only
- **Acceptance Criteria:** Report groups by company; shows hire count, avg CTC, department breakdown
- **Required Evidence:** Report generation test, data accuracy test

### 061 — Outcome Evidence: Add NAAC Auto-Collector (FC-MOD-18-FEAT-01)
- **Task ID:** TASK-FC-20260716-061
- **Priority:** P1
- **Layers:** L_BACKEND, L_QA
- **Engines:** ForgeBuild, ForgeAutomation
- **Matrix:** MATRIX-03
- **Persona Policy:** Canonical only
- **Objective:** Automatically collect evidence for NAAC criteria from existing platform data.
- **DB Objects:** auto_collected_evidence (criterion_id, source_table, query, last_run, data_snapshot)
- **RPCs:** auto_collect_evidence, get_auto_collected_data
- **Edge Functions:** naac-auto-collector (cron)
- **Endpoints:** /api/outcomes/auto-collect
- **Allowed Scope:** Outcome Evidence module + new edge function
- **Acceptance Criteria:** Evidence auto-collected from alumni, placement, events data; snapshot stored with timestamp
- **Required Evidence:** Auto-collection test, data accuracy test, snapshot test

### 062 — Support: Add AI Chatbot (FC-MOD-19-FEAT-01)
- **Task ID:** TASK-FC-20260716-062
- **Priority:** P3
- **Layers:** L_BACKEND, L_FRONTEND, L_QA
- **Engines:** ForgeBuild, ForgeAutomation
- **Matrix:** MATRIX-12
- **Persona Policy:** Canonical only
- **Objective:** AI chatbot for first-line support using existing llmProxy.
- **DB Objects:** chatbot_conversations, chatbot_messages
- **RPCs:** send_chatbot_message, get_chatbot_history
- **Edge Functions:** support-chatbot
- **Endpoints:** /api/support/chatbot
- **Frontend:** ChatbotWidget, ChatbotMessageList
- **Allowed Scope:** Support module + new edge function
- **Acceptance Criteria:** Chatbot answers FAQs; escalates to human when needed; conversation history saved
- **Required Evidence:** FAQ answer test, escalation test, history test

### 063 — Privacy: Add Data Retention Scheduler (FC-MOD-20-FEAT-01)
- **Task ID:** TASK-FC-20260716-063
- **Priority:** P1
- **Layers:** L_BACKEND, L_DATABASE, L_QA
- **Engines:** ForgeBuild, ForgeAutomation
- **Matrix:** MATRIX-03, MATRIX-12
- **Persona Policy:** Canonical only
- **Objective:** Automated data retention enforcement per DPDP compliance.
- **DB Objects:** retention_jobs, retention_execution_log
- **RPCs:** schedule_retention, execute_retention, get_retention_log
- **Edge Functions:** retention-enforcer (cron)
- **Endpoints:** /api/privacy/retention
- **Allowed Scope:** Privacy module + new edge function
- **Acceptance Criteria:** Data older than retention period is anonymized/deleted; log maintained; DPDP compliant
- **Required Evidence:** Retention execution test, log test, DPDP compliance check

### 064 — Admin: Add View-As-Role Feature (FC-MOD-21-FEAT-01)
- **Task ID:** TASK-FC-20260716-064
- **Priority:** P1
- **Layers:** L_BACKEND, L_FRONTEND, L_SECURITY, L_QA
- **Engines:** ForgeBuild
- **Councils:** SecurityComplianceCouncil
- **Matrix:** MATRIX-12
- **Persona Policy:** Canonical only
- **Objective:** Admin can preview the platform as any role (student, alumni, employer, etc.).
- **DB Objects:** (uses existing admin_impersonation_sessions table)
- **RPCs:** start_view_as, end_view_as, get_view_as_session
- **Endpoints:** /api/admin/view-as/:role, /api/admin/view-as/end
- **Frontend:** ViewAsSelector, ViewAsBanner, ViewAsExitButton
- **Allowed Scope:** Admin module only
- **Acceptance Criteria:** Admin sees exactly what the role sees; banner shows view-as mode; all actions are read-only in view-as mode
- **Required Evidence:** View-as test per role, read-only enforcement test, audit log test

### 065 — Admin: Add Bulk User Import (FC-MOD-21-FEAT-02)
- **Task ID:** TASK-FC-20260716-065
- **Priority:** P1
- **Layers:** L_BACKEND, L_FRONTEND, L_QA
- **Engines:** ForgeBuild
- **Matrix:** MATRIX-03
- **Persona Policy:** Canonical only
- **Objective:** Admin can bulk import users via Excel (uses import infrastructure).
- **DB Objects:** (uses import infrastructure from FC-MOD-31)
- **RPCs:** bulk_import_users, validate_user_batch
- **Endpoints:** /api/admin/users/bulk-import
- **Frontend:** BulkUserImporter, UserValidationPreview
- **Allowed Scope:** Admin module + import infrastructure
- **Acceptance Criteria:** Users imported with role assignment; validation catches duplicates; welcome emails sent
- **Required Evidence:** Bulk import test, duplicate detection test, email send test

### 066 — Feature Flags: Add A/B Testing (FC-MOD-22-FEAT-01)
- **Task ID:** TASK-FC-20260716-066
- **Priority:** P3
- **Layers:** L_DATABASE, L_BACKEND, L_FRONTEND, L_QA
- **Engines:** ForgeBuild
- **Matrix:** MATRIX-12
- **Persona Policy:** Canonical only
- **Objective:** Add A/B testing capability on top of feature flags.
- **DB Objects:** ab_tests, ab_test_variants, ab_test_assignments, ab_test_results
- **RPCs:** create_ab_test, assign_variant, get_ab_test_results
- **Endpoints:** /api/ab-tests, /api/ab-tests/:id/results
- **Frontend:** ABTestManager, ABTestResults
- **Allowed Scope:** Feature Flag module only
- **Acceptance Criteria:** Users assigned to variants; results tracked; statistical significance calculated
- **Required Evidence:** Assignment test, results test, significance test

### 067 — Company: Add Company Verification (FC-MOD-23-FEAT-01)
- **Task ID:** TASK-FC-20260716-067
- **Priority:** P1
- **Layers:** L_DATABASE, L_BACKEND, L_FRONTEND, L_SECURITY, L_QA
- **Engines:** ForgeBuild
- **Councils:** SecurityComplianceCouncil
- **Matrix:** MATRIX-03, MATRIX-12
- **Persona Policy:** Canonical only
- **Objective:** Verify companies before they can post jobs (prevent fake employers).
- **DB Objects:** company_verifications (company_id, status, verified_by, documents, verified_at)
- **RPCs:** submit_verification, approve_verification, reject_verification
- **Endpoints:** /api/companies/:id/verify
- **Frontend:** VerificationBadge, VerificationPanel, DocumentUploader
- **Allowed Scope:** Company module only
- **Acceptance Criteria:** Unverified companies can't post jobs; admin can approve/reject; verification badge displayed
- **Required Evidence:** Verification flow test, job posting gate test, badge render test

### 068 — Connections: Add Connection Suggestions (FC-MOD-24-FEAT-01)
- **Task ID:** TASK-FC-20260716-068
- **Priority:** P3
- **Layers:** L_BACKEND, L_FRONTEND, L_QA
- **Engines:** ForgeBuild
- **Matrix:** MATRIX-12
- **Persona Policy:** Canonical only
- **Objective:** Suggest connections based on shared education, industry, skills.
- **DB Objects:** connection_suggestions (user_id, suggested_user_id, reason, score)
- **RPCs:** get_connection_suggestions, dismiss_suggestion
- **Endpoints:** /api/connections/suggestions
- **Frontend:** SuggestionList, SuggestionCard
- **Allowed Scope:** Connections module only
- **Acceptance Criteria:** Suggestions relevant; dismiss works; no duplicate suggestions
- **Required Evidence:** Suggestion relevance test, dismiss test

### 069 — Notifications: Add Notification Digest (FC-MOD-15-FEAT-02)
- **Task ID:** TASK-FC-20260716-069
- **Priority:** P2
- **Layers:** L_BACKEND, L_QA
- **Engines:** ForgeBuild, ForgeAutomation
- **Matrix:** MATRIX-12
- **Persona Policy:** Canonical only
- **Objective:** Daily/weekly notification digest via email (uses existing smart-digest-summary edge function).
- **DB Objects:** notification_digest_preferences (user_id, frequency, last_sent)
- **RPCs:** set_digest_preference, generate_digest
- **Edge Functions:** (uses existing smart-digest-summary)
- **Endpoints:** /api/notifications/digest
- **Frontend:** DigestPreferenceSettings
- **Allowed Scope:** Notifications module only
- **Acceptance Criteria:** Digest generated per preference; email sent; preferences saved
- **Required Evidence:** Digest generation test, email send test, preference test

### 070 — Landing: Add Institution-Specific Landing Pages (FC-MOD-26-FEAT-01)
- **Task ID:** TASK-FC-20260716-070
- **Priority:** P2
- **Layers:** L_FRONTEND, L_BACKEND, L_QA
- **Engines:** ForgeBuild
- **Matrix:** MATRIX-03
- **Persona Policy:** Canonical only
- **Objective:** White-label landing pages per institution (branding, logo, colors, custom content).
- **DB Objects:** institution_landing_config (institution_id, hero_text, logo_url, color_scheme, custom_sections)
- **RPCs:** get_landing_config, update_landing_config
- **Endpoints:** /api/landing/:institutionId
- **Frontend:** DynamicLandingPage, ConfigurableHero, ConfigurableFeatures
- **Allowed Scope:** Landing app + new config table
- **Acceptance Criteria:** Each institution has branded landing page; config updates reflect immediately
- **Required Evidence:** Branded landing test, config update test, responsive test

### 071 — Profile: Add Career Timeline (FC-MOD-07-FEAT-03)
- **Task ID:** TASK-FC-20260716-071
- **Priority:** P2
- **Layers:** L_FRONTEND, L_QA
- **Engines:** ForgeBuild
- **Matrix:** MATRIX-12
- **Persona Policy:** Canonical only
- **Objective:** Visual career timeline on profile page.
- **DB Objects:** (uses existing profile_education, profile_experience)
- **Frontend:** CareerTimeline, TimelineEvent, TimelineFilters
- **Allowed Scope:** Profile module frontend only
- **Acceptance Criteria:** Timeline renders education + experience chronologically; filterable
- **Required Evidence:** Timeline render test, filter test

### 072 — Events: Add Calendar Export (FC-MOD-10-FEAT-03)
- **Task ID:** TASK-FC-20260716-072
- **Priority:** P3
- **Layers:** L_BACKEND, L_FRONTEND, L_QA
- **Engines:** ForgeBuild
- **Matrix:** MATRIX-12
- **Persona Policy:** Canonical only
- **Objective:** Export events to iCal/Google Calendar.
- **DB Objects:** (none)
- **RPCs:** export_events_ical
- **Edge Functions:** ical-generator
- **Endpoints:** /api/events/export/ical
- **Frontend:** CalendarExportButton
- **Allowed Scope:** Events module + new edge function
- **Acceptance Criteria:** iCal file generates correctly; imports to Google Calendar
- **Required Evidence:** iCal validation test, Google Calendar import test

### 073 — Placement: Add Placement Calendar (FC-MOD-17-FEAT-03)
- **Task ID:** TASK-FC-20260716-073
- **Priority:** P2
- **Layers:** L_FRONTEND, L_QA
- **Engines:** ForgeBuild
- **Matrix:** MATRIX-03
- **Persona Policy:** Canonical only
- **Objective:** Calendar view of placement drives for placement officers.
- **DB Objects:** (uses existing placement_drives)
- **Frontend:** PlacementCalendar, DriveCalendarEvent, CalendarFilters
- **Allowed Scope:** Placement module frontend only
- **Acceptance Criteria:** Drives display on calendar; filterable by department/company; clickable to drive detail
- **Required Evidence:** Calendar render test, filter test, click navigation test

### 074 — Admin: Add Audit Log Search (FC-MOD-21-FEAT-03)
- **Task ID:** TASK-FC-20260716-074
- **Priority:** P2
- **Layers:** L_BACKEND, L_FRONTEND, L_QA
- **Engines:** ForgeBuild
- **Matrix:** MATRIX-12
- **Persona Policy:** Canonical only
- **Objective:** Searchable audit log with filters (user, action, date, module).
- **DB Objects:** (uses existing admin audit tables)
- **RPCs:** search_audit_logs, export_audit_logs
- **Endpoints:** /api/admin/audit/search
- **Frontend:** AuditLogSearch, AuditLogFilters, AuditLogExport
- **Allowed Scope:** Admin module only
- **Acceptance Criteria:** Search returns relevant results; filters work; export generates CSV
- **Required Evidence:** Search test, filter test, export test
