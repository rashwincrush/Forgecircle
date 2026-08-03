# FADOS Autopilot Session Log — Placement Officer Ship-Ready Drill

**Run ID:** 2026-08-04-placement-officer
**Project:** ForgeCircle (PROJ-FORGECIRCLE)
**Target Role:** Placement Officer (placement_officer)
**Playbook:** forgeash-ship-ready v1.0
**Date:** 2026-08-04

---

## Stage 0 — Autopilot Bootstrap

### Project Identity
- **Project ID:** PROJ-FORGECIRCLE
- **Git Origin:** https://github.com/forgeashtechnologies-wq/Forgecircle.git
- **Supabase Project Ref:** sjksibkuxvduuuvakwqx (production)
- **Tenant:** Alumni Network (id: 00000000-0000-0000-0000-000000000001)

### PO Journey Stages (11 stages mapped)

| Stage | Name | Key Components |
|---|---|---|
| 1 | Signup | EnhancedRegister.js (PO is self-service selectable) |
| 2 | Approval | ApprovalPendingScreen.jsx |
| 3 | Onboarding | OnboardingWizard.jsx, InstitutionSetupPage.jsx |
| 4 | Dashboard | PlacementDashboard-V3.jsx |
| 5 | Company CRM | AdminCompaniesPage, AdminCompanyDetailPage, AdminCompanyEditPage, AdminCompanyCreatePage |
| 6 | Placement Drives | AdminPlacementDrivesPage, Create, Detail, Edit, CreateJob, LinkJobs |
| 7 | Job Applications | AdminJobApplicationEditPage |
| 8 | Reports & Funnel | AdminPlacementReportsPage, PlacementFunnelChart, DepartmentPlacementReport, JobPostingFunnel |
| 9 | Referral & Audit | AdminReferralImpactPage, AdminPlacementAuditTrailPage |
| 10 | Outcome & Accreditation | OutcomeEvidenceCenterPage, AccreditationReportsPage, NIRF, NAAC, Mentorship, Cohort, AlumniEngagement |
| 11 | Messaging/Events/Settings/Help | MessagingSystem, EventsList, CreateEvent, NotificationSettings, Profile, HelpCenter, SupportWidget |

### PO Sidebar (role-exclusive)
- Allowed groups: `home`, `placement`, `communities`
- PO sees: Home (PlacementDashboard) + Placement module + Communities (Events, Groups)
- Contributions blocked by /alumni-giving path check

### PO Permissions (from Android Permissions.kt)
- access:dashboard, access:placement, manage:company_crm, manage:placement_drives, view:placement_reports, post:jobs, view:jobs, message:users, view:alumni_directory, access:profile_settings

### Test Account
- **Email:** placement.officer@forgecircle.in
- **Auth User ID:** ab03b5b8-3183-47d3-8a58-cee303dc7d15
- **Profile:** full_name="Placement Officer", is_approved=true, approval_status="approved"
- **Tenant Membership:** tenant_id=00000000-0000-0000-0000-000000000001, tenant_role=placement_officer, is_active=true, is_default=true
- **Fix applied:** Set primary_role='placement_officer', account_type='placement_officer' (were NULL)

### Existing Seed Data (already in DB)
- **Placement Drives:** 10+ existing (mix of draft, open statuses)
- **Companies:** 10+ existing (Technology industry, tenant-scoped)
- **Job Applications:** Existing test applications

---

## Stage 1 — Security Gate

### DB Health Check (24 invariants)
- **Result:** 24/24 PASS
- **Script:** supabase/scripts/db_health_check.sql
- **No failures** — carried over from Employer run's DB fixes (2026-08-03)

### RLS Security Audit (PO tables)
All 10 PO-related tables have proper RLS policies:
- placement_drives, placement_eligibility_rules, placement_eligibility_overrides, student_placement_profiles, companies, company_team_members, alumni_referrals, offer_letters, job_applications, jobs
- All use tenant_memberships + has_tenant_permission pattern
- All use `(SELECT auth.uid() AS uid)` subselects (no init plan issues)
- SELECT: tenant-scoped via tenant_memberships check
- INSERT/UPDATE/DELETE: requires `tenant.members.manage` permission
- No cross-tenant leakage, no legacy role reads, no FOR ALL missing USING

---

## Stage 2 — Role Coverage (FSRD Code Audit)

3 read-only subagents launched in parallel:
- Subagent 1: Stages 1-4 (Signup, Approval, Onboarding, Dashboard)
- Subagent 2: Stages 5-8 (Company CRM, Placement Drives, Job Applications, Reports & Funnel)
- Subagent 3: Stages 9-11 (Referral/Audit, Outcome/Accreditation, Messaging/Events/Settings/Help)

Status: IN PROGRESS

---

*Generated: 2026-08-04 | ForgeAsh Ship-Ready Playbook | Placement Officer role*
