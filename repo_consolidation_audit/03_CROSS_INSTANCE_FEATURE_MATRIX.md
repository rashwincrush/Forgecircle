# Phase 3 — Cross-Instance Feature Comparison Matrix

**Audit Date:** 2026-06-09
**Auditor:** FeatureSourceArchivist OS (FADOS V4)
**Mode:** DISCOVERY ONLY
**Canonical Repo:** `Alumni-Standalone-CLEAN-RESCUE`

---

## Comparison Matrix

| Module | Feature | Canonical Repo | Alumni Standalone | Alumni Tenant | Better Version Exists? | Harvest Candidate? | Risk | Decision |
|--------|---------|----------------|-------------------|---------------|------------------------|-------------------|------|----------|
| **Auth** | Email/Password Login | Full + OTP | Full + basic OTP | Full + OTP + 2FA | Alumni Tenant (2FA) | No (CLEAN_RESCUE sufficient) | LOW | KEEP_CANONICAL |
| **Auth** | Registration / Onboarding | Full | Full | Full + TSA Onboarding | Alumni Tenant (TSA) | TSA Onboarding only | MEDIUM | REVIEW_MANUALLY |
| **Auth** | Password Reset (Security Q) | Full | Full | Full | Equal | No | LOW | KEEP_CANONICAL |
| **Auth** | Profile Completion | Full (Genie step) | Basic | Full | CLEAN_RESCUE | No | LOW | KEEP_CANONICAL |
| **Auth** | Role-Based Guards | Full (ACL) | Full | Full + TenantRouteGuard | Alumni Tenant (tenant guard) | Tenant guard logic | MEDIUM | REVIEW_MANUALLY |
| **Auth** | Approval/Rejection/Blocking | Full | Full | Full | Equal | No | LOW | KEEP_CANONICAL |
| **Dashboard** | Alumni Dashboard | Full | Full | Full | Equal | No | LOW | KEEP_CANONICAL |
| **Dashboard** | Admin Dashboard | Full | Full | Full | Equal | No | LOW | KEEP_CANONICAL |
| **Directory** | Alumni Directory | Full (secure) | Full | Full (feature-gated) | Equal | No | LOW | KEEP_CANONICAL |
| **Directory** | Profile View / Share | Full | Full | Full | Equal | No | LOW | KEEP_CANONICAL |
| **Jobs** | Job Feed / Listings | Full | Full | Full + Offers | Alumni Tenant (offer letters) | Offer letter flow | MEDIUM | HARVEST_FROM_SOURCE |
| **Jobs** | Job Details / Apply | Full (ApplyDialog) | Basic (JobApplyForm) | Full (ApplyDialog) | CLEAN_RESCUE | No | LOW | KEEP_CANONICAL |
| **Jobs** | Post Job | Full | Full | Full | Equal | No | LOW | KEEP_CANONICAL |
| **Jobs** | Application Tracking | Full | Full | Full | Equal | No | LOW | KEEP_CANONICAL |
| **Jobs** | Job Alerts | Full | Full | Full | Equal | No | LOW | KEEP_CANONICAL |
| **Jobs** | Admin Job Verification | Full | Full | Full | Equal | No | LOW | KEEP_CANONICAL |
| **Events** | Event Listings | Full | Full | Full | Equal | No | LOW | KEEP_CANONICAL |
| **Events** | Create/Edit Event | Full | Full | Full | Equal | No | LOW | KEEP_CANONICAL |
| **Events** | Event Detail / RSVP | Full | Full | Full | Equal | No | LOW | KEEP_CANONICAL |
| **Events** | Event Moderation | Full | Full | Full | Equal | No | LOW | KEEP_CANONICAL |
| **Groups** | Group Listings | Full | Full | Full + Polls/Resources | Alumni Tenant (polls/resources) | Polls, resources | LOW | HARVEST_FROM_SOURCE |
| **Groups** | Group Detail / Posts | Full | Full | Full + Polls/Resources | Alumni Tenant | Polls, resources | LOW | HARVEST_FROM_SOURCE |
| **Groups** | Group Management | Full | Full | Full | Equal | No | LOW | KEEP_CANONICAL |
| **Mentorship** | Mentorship Hub | Full | Full | Full | Equal | No | LOW | KEEP_CANONICAL |
| **Mentorship** | Find Mentors | Full | Full | Full | Equal | No | LOW | KEEP_CANONICAL |
| **Mentorship** | My Mentorships | Full | Full | Full | Equal | No | LOW | KEEP_CANONICAL |
| **Mentorship** | Request Management | Full | Full | Full | Equal | No | LOW | KEEP_CANONICAL |
| **Mentorship** | Mentor Settings | Full | Full | Full | Equal | No | LOW | KEEP_CANONICAL |
| **Mentorship** | Admin Mentor Approvals | Full | Full | Full | Equal | No | LOW | KEEP_CANONICAL |
| **Messages** | Direct Messaging | Full | Full | Full | Equal | No | LOW | KEEP_CANONICAL |
| **Notifications** | Notification Center | Full | Full | Full + Batching | Alumni Tenant (batching) | Notification batching | LOW | HARVEST_FROM_SOURCE |
| **Companies** | Company Profile | Full | Full | Full | Equal | No | LOW | KEEP_CANONICAL |
| **Admin** | User Management | Full (users page) | Full | Full + RBAC perms | Alumni Tenant (RBAC tables) | RBAC tables/logic | HIGH | REVIEW_MANUALLY |
| **Admin** | Analytics | Full | Full | Full | Equal | No | LOW | KEEP_CANONICAL |
| **Admin** | Data Tools / CSV | Full | Full | Full + Roster Ingest | Alumni Tenant (roster ingest) | Alumni roster ingest | LOW | HARVEST_FROM_SOURCE |
| **Admin** | Settings / Security | Full | Full | Full | Equal | No | LOW | KEEP_CANONICAL |
| **Admin** | Activity Logs | Full | Full | Full + Audit Archive | Alumni Tenant (archive) | Audit archive table | LOW | HARVEST_FROM_SOURCE |
| **Admin** | Email Templates | Full (UI + editor) | Missing | Missing | CLEAN_RESCUE only | No | LOW | KEEP_CANONICAL |
| **Admin** | Insights / Narrative | Full | Missing | Missing | CLEAN_RESCUE only | No | LOW | KEEP_CANONICAL |
| **News** | News Feed / Admin | Full | Missing | Full (basic) | CLEAN_RESCUE | No | LOW | KEEP_CANONICAL |
| **Pricing** | Pricing / Plan Upgrade | Full | Missing | Missing | CLEAN_RESCUE only | No | LOW | KEEP_CANONICAL |
| **Landing** | Marketing Landing Page | Full (Next.js) | Missing | Missing | CLEAN_RESCUE only | No | LOW | KEEP_CANONICAL |
| **Legal** | Terms, Privacy, Help, Contact | Full | Full | Full + About | Equal (About is minor) | No | LOW | KEEP_CANONICAL |
| **AI** | Groq AI Job Assistant | Full | Missing | Missing | CLEAN_RESCUE only | No | LOW | KEEP_CANONICAL |
| **AI** | Mentor Match / Job Fit | Full | Missing | Missing | CLEAN_RESCUE only | No | LOW | KEEP_CANONICAL |
| **AI** | Tone Rewrite | Full | Missing | Missing | CLEAN_RESCUE only | No | LOW | KEEP_CANONICAL |
| **AI** | Graduation Transition Agent | Full | Missing | Missing | CLEAN_RESCUE only | No | LOW | KEEP_CANONICAL |
| **Email** | SMTP Config | Full | Missing | Missing | CLEAN_RESCUE only | No | LOW | KEEP_CANONICAL |
| **Email** | Email Worker / Queue | Full | Missing | Missing | CLEAN_RESCUE only | No | LOW | KEEP_CANONICAL |
| **Email** | Template System / Webhook | Full | Missing | Missing | CLEAN_RESCUE only | No | LOW | KEEP_CANONICAL |
| **Email** | Weekly Digest | Full | Missing | Missing | CLEAN_RESCUE only | No | LOW | KEEP_CANONICAL |
| **Email** | Event Broadcast / Reminders | Full | Missing | Missing | CLEAN_RESCUE only | No | LOW | KEEP_CANONICAL |
| **Storage** | Avatars / Signed URLs | Full | Full | Full | Equal | No | LOW | KEEP_CANONICAL |
| **Storage** | Resumes | Full | Full | Full | Equal | No | LOW | KEEP_CANONICAL |
| **Testing** | Jest / RTL Unit Tests | Full | Full | Full + Vitest | Alumni Tenant (Vitest/Playwright) | Vitest config + tests | LOW | HARVEST_FROM_SOURCE |
| **Testing** | k6 Load Tests | Full (13 scripts) | Missing | Missing | CLEAN_RESCUE only | No | LOW | KEEP_CANONICAL |
| **Security** | RLS / SECURITY DEFINER | Full (60+ migrations) | Full | Full + Complete RLS | Alumni Tenant (complete_rls migration) | Additional RLS policies | MEDIUM | REVIEW_MANUALLY |
| **Security** | User Blocking | Full | Full | Full | Equal | No | LOW | KEEP_CANONICAL |
| **Tenant** | Multi-Tenant Console | Missing | Missing | Full | Alumni Tenant only | Console admin, institute owner planes | HIGH | DO_NOT_TOUCH (tenant-specific) |
| **Tenant** | Feature Flags / Kill Switches | Missing | Missing | Full | Alumni Tenant only | Feature flag hooks/tables | MEDIUM | DO_NOT_TOUCH (tenant-specific) |
| **Tenant** | TSA Onboarding | Missing | Missing | Full | Alumni Tenant only | TSA onboarding components | MEDIUM | DO_NOT_TOUCH (tenant-specific) |
| **Tenant** | Cross-Tenant Sharing | Missing | Missing | Partial (DB only) | Alumni Tenant only | Cross-tenant tables | HIGH | DO_NOT_TOUCH (tenant-specific) |
| **Tenant** | Health Monitoring / Alerts | Missing | Missing | Full | Alumni Tenant only | Health dashboard, alert tables | MEDIUM | DO_NOT_TOUCH (tenant-specific) |
| **Tenant** | Rate Limiting / Cron | Missing | Missing | DB only | Alumni Tenant only | Rate limit tables, cron jobs | LOW | DO_NOT_TOUCH (tenant-specific) |
| **Tenant** | Data Export / GDPR | Missing | Missing | DB only | Alumni Tenant only | Export/import tables | LOW | DO_NOT_TOUCH (tenant-specific) |
| **Archive** | FastAPI Backend | Missing | In archive/ | In archive/ | Alumni Standalone / Tenant | Python backend routers | LOW | ARCHIVE_ONLY |
| **Archive** | Capacitor Mobile App | Missing | In archive/ | Missing | Alumni Standalone only | Mobile app shell | LOW | ARCHIVE_ONLY |
| **Archive** | Documentation | Missing | In archive/docs/ | Missing | Alumni Standalone only | Project docs | LOW | ARCHIVE_ONLY |

---

## Harvest Candidate Summary

| Harvest Candidate | Source Instance | Why Harvest | Risk Level |
|-------------------|-----------------|-------------|------------|
| **Job Offer Letter Flow** | Alumni Tenant | CLEAN_RESCUE missing offer sending/response | LOW |
| **Group Polls & Resources** | Alumni Tenant | CLEAN_RESCUE has DB tables but limited UI | LOW |
| **Notification Batching** | Alumni Tenant | CLEAN_RESCUE lacks batching logic/triggers | LOW |
| **Alumni Roster CSV Ingest** | Alumni Tenant | Bulk import from roster file | LOW |
| **Audit Log Archive** | Alumni Tenant | Partitioning/archival of audit logs | LOW |
| **Vitest + Playwright Test Infrastructure** | Alumni Tenant | Better testing framework than Jest alone | LOW |
| **TSA Onboarding Components** | Alumni Tenant | Could be adapted for standalone onboarding | MEDIUM |
| **RBAC Permission Tables** | Alumni Tenant | More granular than simple role checks | HIGH |
| **Complete RLS Policies** | Alumni Tenant | Additional hardening migrations | MEDIUM |
| **Mobile App Shell (Capacitor)** | Alumni Standalone | Could be revived for mobile | LOW |
| **FastAPI Backend Routers** | Alumni Standalone / Tenant | Reference for future backend needs | LOW |

---

## Do Not Touch (Tenant-Specific)

These features are tightly coupled to multi-tenant architecture and should NOT be merged into the standalone product without major refactoring:

- Product Owner / Console Admin plane
- Institute Owner plane
- Portal Admin plane
- TenantRouteGuard and tenant context
- Institution feature flags / kill switches
- Cross-tenant discovery / sharing tables
- Health monitoring dashboard (platform-level)
- Rate limiting system (multi-tenant scoped)
- Data export / GDPR purge (tenant-scoped)

---

*End of Phase 3. No files were modified.*
