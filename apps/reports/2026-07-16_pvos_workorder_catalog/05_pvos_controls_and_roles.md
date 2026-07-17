# Section 05 — PVOS Control Family Verification: 10 Work Orders

### 095 — PVOS Family 1: SCOPE Controls Verification
- **Task ID:** TASK-FC-20260716-095
- **Priority:** P1
- **Layers:** L_QA, L_SECURITY, L_BACKEND, L_FRONTEND
- **Engines:** ForgeQA
- **Councils:** QAEvidenceCouncil, TechnicalAuditCouncil
- **Matrix:** MATRIX-12, MATRIX-13
- **Persona Policy:** Canonical only
- **Objective:** Verify all SCOPE family controls: module boundary integrity, feature flag coverage, manifest-to-implementation parity, route-to-permission parity.
- **Controls:** 1.1 Module boundary, 1.2 Feature flag coverage, 1.3 Manifest parity, 1.4 Route-to-permission parity
- **Allowed Scope:** Read-only audit across all modules
- **Forbidden Scope:** No code changes — create separate work orders for fixes
- **Acceptance Criteria:** All 4 scope controls have verdicts (Pass/Fail) with evidence
- **Required Evidence:** Module boundary audit, feature flag coverage report, manifest parity report, route-permission parity report

### 096 — PVOS Family 2: WORKFLOW Controls Verification
- **Task ID:** TASK-FC-20260716-096
- **Priority:** P0
- **Layers:** L_QA, L_BACKEND, L_FRONTEND
- **Engines:** ForgeQA
- **Councils:** QAEvidenceCouncil
- **Matrix:** MATRIX-03, MATRIX-12
- **Persona Policy:** Canonical only
- **Objective:** Verify all WORKFLOW family controls: 8 end-to-end role-based workflows.
- **Controls:** 2.1 Alumni signup→approval→directory, 2.2 Student→placement→offer, 2.3 Mentor matching→session→feedback, 2.4 Employer→job post→applications, 2.5 Admin invite→join→role, 2.6 Event→RSVP→attendance→feedback, 2.7 Alumni giving→contribution→leaderboard, 2.8 Privacy DSR→export→deletion
- **Allowed Scope:** Read-only workflow testing across all modules
- **Acceptance Criteria:** All 8 workflow controls have verdicts with evidence
- **Required Evidence:** End-to-end workflow test per control, screenshot/video evidence, failure log

### 097 — PVOS Family 3: DATA Controls Verification
- **Task ID:** TASK-FC-20260716-097
- **Priority:** P0
- **Layers:** L_DATABASE, L_SECURITY, L_QA
- **Engines:** ForgeQA
- **Councils:** SecurityComplianceCouncil, QAEvidenceCouncil
- **Matrix:** MATRIX-03, MATRIX-12
- **Persona Policy:** Canonical only
- **Objective:** Verify all DATA family controls: RLS, RLS bypass, tenant isolation, audit immutability, constraints, soft delete, PII redaction.
- **Controls:** 3.1 RLS on every table, 3.2 RLS bypass via views, 3.3 Tenant isolation, 3.4 Audit trail immutability, 3.5 Data validation constraints, 3.6 Soft delete consistency, 3.7 PII redaction
- **Allowed Scope:** Read-only database audit
- **Acceptance Criteria:** All 7 data controls have verdicts with evidence
- **Required Evidence:** RLS policy audit, bypass test, tenant isolation test, immutability test, constraint audit, soft delete audit, PII redaction audit

### 098 — PVOS Family 4: UX Controls Verification
- **Task ID:** TASK-FC-20260716-098
- **Priority:** P1
- **Layers:** L_UIUX_PRODUCT, L_QA, L_FRONTEND
- **Engines:** ForgeQA
- **Councils:** QAEvidenceCouncil
- **Matrix:** MATRIX-03, MATRIX-12
- **Persona Policy:** Canonical only
- **Objective:** Verify all UX family controls: first-time user journey, empty states, error states, mobile responsiveness, accessibility, vernacular.
- **Controls:** 4.1 First-time user journey, 4.2 Empty states, 4.3 Error states, 4.4 Mobile responsiveness, 4.5 Accessibility (WCAG), 4.6 Vernacular support
- **Allowed Scope:** Read-only UX audit
- **Acceptance Criteria:** All 6 UX controls have verdicts with evidence
- **Required Evidence:** First-time user journey test, empty state audit, error state audit, mobile responsive test, accessibility audit, i18n coverage report

### 099 — PVOS Family 5: DOMAIN (EdTech) Controls Verification
- **Task ID:** TASK-FC-20260716-099
- **Priority:** P0
- **Layers:** L_QA, L_BACKEND, L_DATABASE, L_FOUNDER
- **Engines:** ForgeQA
- **Councils:** ClaimSafetyCouncil, QAEvidenceCouncil, ProductDecisionCouncil
- **Matrix:** MATRIX-03, MATRIX-12
- **Persona Policy:** Canonical only
- **Objective:** Verify all EdTech domain controls: NAAC, NIRF, IPRS, DPDP, multi-institution, discipline fields, accreditation trail, stakeholder survey, WhatsApp, vernacular.
- **Controls:** 5.1 NAAC evidence, 5.2 NIRF outcome, 5.3 IPRS offer, 5.4 DPDP compliance, 5.5 Multi-institution, 5.6 Discipline fields, 5.7 Accreditation audit trail, 5.8 Stakeholder survey, 5.9 WhatsApp, 5.10 Vernacular
- **Allowed Scope:** Read-only domain audit
- **Acceptance Criteria:** All 10 EdTech controls have verdicts with evidence
- **Required Evidence:** NAAC evidence audit, NIRF format check, IPRS compliance check, DPDP compliance report, multi-tenant test, discipline field test, audit trail test, survey test, WhatsApp integration check, i18n coverage

### 100 — PVOS Family 6: ADMIN Controls Verification
- **Task ID:** TASK-FC-20260716-100
- **Priority:** P1
- **Layers:** L_QA, L_SECURITY, L_FRONTEND
- **Engines:** ForgeQA
- **Councils:** QAEvidenceCouncil, SecurityComplianceCouncil
- **Matrix:** MATRIX-12
- **Persona Policy:** Canonical only
- **Objective:** Verify all ADMIN family controls: user management, feature flag toggling, package management, content moderation, bulk operations, audit log access, view-as-role.
- **Controls:** 6.1 User management, 6.2 Feature flag toggling, 6.3 Package/entitlement, 6.4 Content moderation, 6.5 Bulk operations, 6.6 Audit log access, 6.7 View-as-role
- **Allowed Scope:** Read-only admin audit
- **Acceptance Criteria:** All 7 admin controls have verdicts with evidence
- **Required Evidence:** User management test, flag toggle test, package test, moderation test, bulk operation test, audit log test, view-as test

### 101 — PVOS Family 7: SECURITY Controls Verification
- **Task ID:** TASK-FC-20260716-101
- **Priority:** P0
- **Layers:** L_SECURITY, L_QA, L_DATABASE
- **Engines:** ForgeQA
- **Councils:** SecurityComplianceCouncil, QAEvidenceCouncil
- **Matrix:** MATRIX-03, MATRIX-12
- **Persona Policy:** Canonical only
- **Objective:** Verify all SECURITY family controls: RLS bypass, privilege escalation, function grants, rate limiting, PII protection, secret management, CORS/headers, FOR ALL USING.
- **Controls:** 7.1 RLS bypass, 7.2 Privilege escalation, 7.3 Function execution grants, 7.4 Rate limiting, 7.5 PII protection, 7.6 Secret management, 7.7 CORS/headers, 7.8 FOR ALL USING
- **Allowed Scope:** Read-only security audit
- **Acceptance Criteria:** All 8 security controls have verdicts with evidence
- **Required Evidence:** RLS bypass test, privilege escalation test, function grant audit, rate limit test, PII audit, secret scan, header scan, FOR ALL USING check

### 102 — PVOS Family 8: INTEGRATION Controls Verification
- **Task ID:** TASK-FC-20260716-102
- **Priority:** P1
- **Layers:** L_QA, L_BACKEND
- **Engines:** ForgeQA
- **Councils:** QAEvidenceCouncil
- **Matrix:** MATRIX-12
- **Persona Policy:** Canonical only
- **Objective:** Verify all INTEGRATION family controls: email, Telegram, WhatsApp, Google Calendar, AI/LLM, SSO, payment, ERP/SIS.
- **Controls:** 8.1 Email, 8.2 Telegram, 8.3 WhatsApp, 8.4 Google Calendar, 8.5 AI/LLM, 8.6 SSO, 8.7 Payment, 8.8 ERP/SIS
- **Allowed Scope:** Read-only integration audit
- **Acceptance Criteria:** All 8 integration controls have verdicts with evidence
- **Required Evidence:** Email delivery test, Telegram test, WhatsApp test, calendar test, LLM test, SSO test, payment test, ERP test

### 103 — PVOS Family 9: PERFORMANCE Controls Verification
- **Task ID:** TASK-FC-20260716-103
- **Priority:** P2
- **Layers:** L_QA, L_BACKEND, L_FRONTEND, L_DEVOPS
- **Engines:** ForgeQA
- **Councils:** TechnicalAuditCouncil, QAEvidenceCouncil
- **Matrix:** MATRIX-12
- **Persona Policy:** Canonical only
- **Objective:** Verify all PERFORMANCE family controls: search, query optimization, cold starts, bundle size, realtime.
- **Controls:** 9.1 Search performance, 9.2 Query optimization, 9.3 Edge function cold starts, 9.4 Frontend bundle, 9.5 Realtime performance
- **Allowed Scope:** Read-only performance audit
- **Acceptance Criteria:** All 5 performance controls have verdicts with evidence
- **Required Evidence:** Search benchmark, query analysis, cold start timing, bundle analysis, realtime load test

### 104 — PVOS Family 10: RELEASE Controls Verification
- **Task ID:** TASK-FC-20260716-104
- **Priority:** P1
- **Layers:** L_QA, L_DEVOPS
- **Engines:** ForgeQA
- **Councils:** QAEvidenceCouncil
- **Matrix:** MATRIX-12
- **Persona Policy:** Canonical only
- **Objective:** Verify all RELEASE family controls: CI/CD, migration workflow, rollback, feature flag gating, E2E, unit tests, DB health check.
- **Controls:** 10.1 CI/CD, 10.2 Migration workflow, 10.3 Rollback, 10.4 Feature flag gating, 10.5 E2E coverage, 10.6 Unit test coverage, 10.7 DB health check
- **Allowed Scope:** Read-only release audit
- **Acceptance Criteria:** All 7 release controls have verdicts with evidence
- **Required Evidence:** CI pipeline audit, migration workflow audit, rollback test, flag gating test, E2E coverage report, unit test report, db_health_check.sql output

---

# Section 06 — New Roles & Permissions: 9 Work Orders

### 105 — Role: Institution Admin
- **Task ID:** TASK-FC-20260716-105
- **Priority:** P0
- **Layers:** L_DATABASE, L_SECURITY, L_BACKEND, L_QA
- **Engines:** ForgeBuild
- **Councils:** SecurityComplianceCouncil
- **Matrix:** MATRIX-03, MATRIX-12
- **Persona Policy:** Canonical only
- **Objective:** Add Institution Admin role — manages one institution, can't see other institutions.
- **DB Objects:** ALTER profiles role CHECK constraint add 'institution_admin'; institution_admin_permissions
- **RPCs:** is_institution_admin, get_institution_scope
- **RLS:** All tenant-scoped tables: `tenant_id = current_tenant_id() AND (role = 'institution_admin' OR fc_is_super_admin())`
- **Allowed Scope:** Auth/RLS system
- **Acceptance Criteria:** Institution admin can only see their institution's data; can manage users in their institution; can't access other institutions
- **Required Evidence:** RLS isolation test, user management test, cross-institution access denial test

### 106 — Role: NAAC Coordinator
- **Task ID:** TASK-FC-20260716-106
- **Priority:** P1
- **Layers:** L_DATABASE, L_SECURITY, L_BACKEND, L_QA
- **Engines:** ForgeBuild
- **Councils:** SecurityComplianceCouncil, ClaimSafetyCouncil
- **Matrix:** MATRIX-03
- **Persona Policy:** Canonical only
- **Objective:** Add NAAC Coordinator role — can access evidence center, generate NAAC reports, can't modify placement data.
- **DB Objects:** ALTER profiles role CHECK constraint add 'naac_coordinator'; naac_coordinator_permissions
- **RPCs:** is_naac_coordinator, get_naac_scope
- **RLS:** Read-only access to placement, outcome, alumni data; write access to evidence center
- **Allowed Scope:** Auth/RLS + evidence center + report studio
- **Acceptance Criteria:** NAAC coordinator can generate reports and manage evidence; can't modify source data
- **Required Evidence:** Report generation test, evidence management test, source data write denial test

### 107 — Role: NIRF Data Entry
- **Task ID:** TASK-FC-20260716-107
- **Priority:** P1
- **Layers:** L_DATABASE, L_SECURITY, L_BACKEND, L_QA
- **Engines:** ForgeBuild
- **Matrix:** MATRIX-03
- **Persona Policy:** Canonical only
- **Objective:** Add NIRF Data Entry role — can enter/edit NIRF outcome data, can't access other modules.
- **DB Objects:** ALTER profiles role CHECK constraint add 'nirf_data_entry'; nirf_data_permissions
- **RPCs:** is_nirf_data_entry, get_nirf_scope
- **RLS:** Write access to NIRF data tables only; read access to placement data
- **Allowed Scope:** Auth/RLS + NIRF report module
- **Acceptance Criteria:** NIRF data entry can input outcome data; can't access admin or other modules
- **Required Evidence:** Data entry test, access denial test for other modules

### 108 — Role: Alumni Coordinator
- **Task ID:** TASK-FC-20260716-108
- **Priority:** P1
- **Layers:** L_DATABASE, L_SECURITY, L_BACKEND, L_QA
- **Engines:** ForgeBuild
- **Matrix:** MATRIX-03
- **Persona Policy:** Canonical only
- **Objective:** Add Alumni Coordinator role — manages alumni engagement, events, campaigns.
- **DB Objects:** ALTER profiles role CHECK constraint add 'alumni_coordinator'; alumni_coordinator_permissions
- **RLS:** Write access to events, campaigns, news; read access to alumni directory
- **Allowed Scope:** Auth/RLS + events + campaigns + news
- **Acceptance Criteria:** Alumni coordinator can manage events and campaigns; can't access placement or admin
- **Required Evidence:** Event management test, campaign test, access denial test

### 109 — Role: Mentor Coordinator
- **Task ID:** TASK-FC-20260716-109
- **Priority:** P2
- **Layers:** L_DATABASE, L_SECURITY, L_BACKEND, L_QA
- **Engines:** ForgeBuild
- **Matrix:** MATRIX-03
- **Persona Policy:** Canonical only
- **Objective:** Add Mentor Coordinator role — manages mentorship program, matches, analytics.
- **DB Objects:** ALTER profiles role CHECK constraint add 'mentor_coordinator'
- **RLS:** Write access to mentorship module; read access to profiles
- **Allowed Scope:** Auth/RLS + mentorship module
- **Acceptance Criteria:** Mentor coordinator can manage mentorship; can't access placement or billing
- **Required Evidence:** Mentorship management test, access denial test

### 110 — Role: Event Coordinator
- **Task ID:** TASK-FC-20260716-110
- **Priority:** P2
- **Layers:** L_DATABASE, L_SECURITY, L_BACKEND, L_QA
- **Engines:** ForgeBuild
- **Matrix:** MATRIX-03
- **Persona Policy:** Canonical only
- **Objective:** Add Event Coordinator role — manages events only.
- **DB Objects:** ALTER profiles role CHECK constraint add 'event_coordinator'
- **RLS:** Write access to events module only; read access to directory
- **Allowed Scope:** Auth/RLS + events module
- **Acceptance Criteria:** Event coordinator can manage events; can't access other modules
- **Required Evidence:** Event management test, access denial test

### 111 — Role: Employer Coordinator
- **Task ID:** TASK-FC-20260716-111
- **Priority:** P2
- **Layers:** L_DATABASE, L_SECURITY, L_BACKEND, L_QA
- **Engines:** ForgeBuild
- **Matrix:** MATRIX-03
- **Persona Policy:** Canonical only
- **Objective:** Add Employer Coordinator role — manages employer relationships, verifies companies, approves job posts.
- **DB Objects:** ALTER profiles role CHECK constraint add 'employer_coordinator'
- **RLS:** Write access to companies, job approvals; read access to jobs, applications
- **Allowed Scope:** Auth/RLS + companies + jobs
- **Acceptance Criteria:** Employer coordinator can verify companies and approve jobs; can't access placement or billing
- **Required Evidence:** Company verification test, job approval test, access denial test

### 112 — Role: Read-Only Auditor
- **Task ID:** TASK-FC-20260716-112
- **Priority:** P1
- **Layers:** L_DATABASE, L_SECURITY, L_BACKEND, L_QA
- **Engines:** ForgeBuild
- **Councils:** SecurityComplianceCouncil, ClaimSafetyCouncil
- **Matrix:** MATRIX-03, MATRIX-12
- **Persona Policy:** Canonical only
- **Objective:** Add Read-Only Auditor role — can view all data but modify nothing. For NAAC/external auditors.
- **DB Objects:** ALTER profiles role CHECK constraint add 'auditor'; auditor_access_log
- **RLS:** SELECT-only on all tables; no INSERT/UPDATE/DELETE
- **Allowed Scope:** Auth/RLS system
- **Acceptance Criteria:** Auditor can view all data; every view is logged; no modifications possible
- **Required Evidence:** Read access test per module, write denial test, access log test

### 113 — Role: Placement Officer Upgrade
- **Task ID:** TASK-FC-20260716-113
- **Priority:** P1
- **Layers:** L_DATABASE, L_SECURITY, L_BACKEND, L_QA
- **Engines:** ForgeBuild
- **Councils:** SecurityComplianceCouncil
- **Matrix:** MATRIX-03
- **Persona Policy:** Canonical only
- **Objective:** Upgrade existing Placement Officer role with tenant scoping and enhanced permissions.
- **DB Objects:** ALTER placement_officer_permissions add tenant_id; update RLS policies
- **RLS:** Placement officer sees only their institution's placement data
- **Allowed Scope:** Auth/RLS + placement module
- **Acceptance Criteria:** Placement officer scoped to institution; can manage drives, offers, eligibility; can't see other institutions
- **Required Evidence:** Tenant scoping test, placement management test, cross-institution denial test
