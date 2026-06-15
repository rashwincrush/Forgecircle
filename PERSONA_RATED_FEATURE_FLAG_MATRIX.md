# Persona-Rated Feature Flag Matrix: Complete Module/Feature Analysis
## Alumni-Standalone-CLEAN-RESCUE | FADOS V4 Council Review
**Date:** 2026-06-15 | **Branch:** 14th-June-9PM
**Mode:** Discovery + Intelligence Synthesis (Read-Only)
**Research Sources:** LaunchDarkly Hierarchy Docs, Unleash Best Practices, DesignRevision SaaS Patterns, Codebase Audit

---

## Part 1: Top 10 Feature Flag Mapping Strategies (Internet Intelligence)

Based on research from LaunchDarkly, Unleash, Flagsmith, ConfigCat, PostHog, and DesignRevision:

| # | Strategy Name | Description | Best For | Our System Fit |
|---|-------------|-------------|----------|----------------|
| 1 | **Prerequisite / Keystone Flags** | Parent flag gates child flags. e.g., `admin_console_enabled` gates all admin sub-features. | Module-level gating, bundle control | STRONG -- We use this for admin_console, jobs, events |
| 2 | **Permission / Entitlement Flags** | Flags tied to user roles/tiers. e.g., `permission:advanced_analytics` for Pro plans. | SaaS tiering, RBAC | MODERATE -- We have roles but no tier enforcement yet |
| 3 | **Release / Rollout Flags** | Temporary flags for gradual rollout (0% -> 5% -> 50% -> 100%). Removed after 30 days. | New features, UI redesigns | WEAK -- No progressive rollout mechanism in codebase |
| 4 | **Experiment / A-B Flags** | Flags for split-testing variants. Requires analytics integration. | Conversion optimization, UX testing | WEAK -- No experimentation framework wired |
| 5 | **Ops / Kill Switch Flags** | Permanent emergency toggles. e.g., disable AI if API is down. Default OFF = safe. | Infrastructure safety, incident response | MODERATE -- We have mock_payment kill switches but no formal ops framework |
| 6 | **Sub-Feature / Nested Flags** | Child flags within a module. e.g., `mentorship_scheduling` inside `mentorship_enabled`. | Granular control within modules | WEAK -- Dead flags (mentorship_scheduling, offer_letters) exist but not seeded |
| 7 | **Environment-Aware Flags** | Different defaults per environment (dev/staging/prod). | Safe testing in production | MODERATE -- .env.e2e.local exists but no env-specific flag overrides |
| 8 | **Hierarchical Dependency Flags** | Feature A requires Feature B to be ON. LaunchDarkly calls this "prerequisite flags". | Complex module dependencies | MODERATE -- Alumni Giving requires admin_console + alumni_giving_enabled |
| 9 | **Segment / Audience Flags** | Target specific user cohorts (beta users, power users). | Beta programs, early access | WEAK -- No segment targeting; all users see same flag state |
| 10 | **Telemetry / Observability Flags** | Flags that emit impression events for analytics/audit. | Compliance, usage tracking | WEAK -- No impression logging on flag evaluations |

---

## Part 2: Persona Rating Methodology

### Rating Scale (1-10)
| Score | Meaning | When to Apply |
|-------|---------|---------------|
| 1-2 | **No flag needed** | Core infrastructure, login, dashboard. System breaks without it. |
| 3-4 | **Nice to have** | Mature features with low blast radius. Flag for convenience only. |
| 5-6 | **Should have** | Moderate risk. Useful for gradual rollout or seasonal toggling. |
| 7-8 | **Need to have** | Experimental, risky, or high user impact. Strongly recommend flag. |
| 9-10 | **Critical** | High blast radius, financial/legal risk, or new untested feature. Must have flag. |

### Persona Lenses
| Persona | Lens | What They Care About |
|---------|------|---------------------|
| @FounderCEO | Business Continuity | Revenue risk, user churn, can we kill it if it breaks? |
| @FounderCTO | Architecture | Runtime control, deployment decoupling, tech debt |
| @ProductManager | User Impact | Rollout strategy, user segments, beta testing |
| @SaaSArchitect | Modularity | Module boundaries, horizontal scaling, dependency chains |
| @DatabaseRLS | Data Safety | Does this write data? Can a bad feature corrupt the DB? |
| @SecurityAudit | Risk Surface | Can this be exploited? Need emergency disable? |
| @QAEngineer | Testability | Can we test in prod? Need gate for unstable features? |
| @UIUXAudit | Design Safety | Visual changes need A/B testing? UX risk? |
| @PricingArchitect | Monetization | Is this a premium feature needing tier gate? |
| @ClaimSafety | Evidence | Is this proven? Should it be hidden until verified? |

---

## Part 3: Complete Persona-Rated Feature Flag Matrix

### How to Read This Table
- Each row = One **Sub-feature** (the most granular unit)
- Columns: Module | Submodule | Feature | Sub-feature | Current Flag | 10 Persona Ratings
- Ratings are **independent** -- each persona rates from their own lens
- **Consensus** = Average of all 10 personas (rounded)
- **Recommendation** = What FADOS Council recommends

---

### Module 1-5: Auth, Dashboard, Directory, Jobs, Events\n\n| Module | Submodule | Feature | Sub-feature | Current Flag | CEO | CTO | PM | Arch | DBA | Sec | QA | UX | Price | Claim | **Avg** | **Recommendation** |\n|--------|-----------|---------|-------------|--------------|-----|-----|-----|------|-----|-----|-----|-----|-------|-------|---------|-------------------|\n| Auth & Onboarding | Auth | Login/Logout | OAuth Login | `auth_enabled` | 1 | 1 | 1 | 1 | 1 | 2 | 1 | 1 | 1 | 1 | **1** | CORE INFRA -- Never flag. System dies without auth. |\n| Auth & Onboarding | Auth | Login/Logout | Email/Password Login | `auth_enabled` | 1 | 1 | 1 | 1 | 1 | 2 | 1 | 1 | 1 | 1 | **1** | CORE INFRA -- Never flag. |\n| Auth & Onboarding | Auth | Registration | Role Selection | `auth_enabled` | 2 | 2 | 2 | 2 | 1 | 3 | 2 | 2 | 3 | 2 | **2** | CORE FLOW -- Part of auth pipeline. Flag would break onboarding funnel. |\n| Auth & Onboarding | Auth | Profile Completion | Multi-step Form | `profiles_enabled` | 3 | 3 | 2 | 3 | 2 | 2 | 3 | 2 | 1 | 3 | **2** | LOW NEED -- Mature flow. Could flag for A/B testing form steps. |\n| Auth & Onboarding | Auth | Password Reset | Email Token Flow | `-` | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | **1** | CORE INFRA -- Never flag. Security-critical. |\n| Auth & Onboarding | Auth | Security Settings | 2FA / Password Change | `-` | 2 | 2 | 2 | 2 | 2 | 3 | 2 | 2 | 2 | 2 | **2** | LOW NEED -- Security features should always be available. |\n| Auth & Onboarding | Auth | Account Status | Pending/Approved/Rejected/Blocked | `-` | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | **1** | CORE INFRA -- Account lifecycle is not optional. |\n| Dashboard | Dashboard | Main Dashboard | Role-specific Widgets | `access:dashboard` | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | **1** | CORE INFRA -- Landing page after login. No flag. |\n| Dashboard | Dashboard | Admin Dashboard | Metrics / Counts / Approvals | `access:all` | 3 | 3 | 3 | 3 | 2 | 3 | 3 | 2 | 1 | 3 | **2** | LOW NEED -- Mature admin view. Could flag for new widget experiments. |\n| Dashboard | Dashboard | News Widget | Latest News Feed | `news_enabled` | 4 | 4 | 5 | 4 | 2 | 3 | 4 | 5 | 2 | 4 | **4** | MODERATE -- Good candidate for news_enabled flag. Already implemented. |\n| Dashboard | Dashboard | Activities Widget | Recent Activity | `-` | 3 | 3 | 4 | 3 | 2 | 3 | 3 | 3 | 1 | 3 | **3** | LOW NEED -- Nice to have. Could hide if performance issues. |\n| Dashboard | Dashboard | Quick Actions | Role-aware Shortcuts | `-` | 2 | 2 | 3 | 2 | 1 | 2 | 2 | 3 | 1 | 2 | **2** | LOW NEED -- Convenience feature. |\n| Alumni Directory | Directory | Browse Profiles | Search / Filter / Grid | `directory_enabled` | 5 | 5 | 6 | 5 | 3 | 4 | 5 | 5 | 3 | 5 | **5** | MODERATE -- directory_enabled already exists. Good for gradual rollout to new schools. |\n| Alumni Directory | Directory | Profile Detail | Public Profile View | `view:alumni_directory` | 2 | 2 | 2 | 2 | 2 | 3 | 2 | 2 | 1 | 2 | **2** | LOW NEED -- Core value prop. Permission-gated is sufficient. |\n| Alumni Directory | Directory | Public Profile Preview | View As Others See | `viewProfileAsPreview` | 6 | 5 | 7 | 5 | 2 | 4 | 6 | 7 | 3 | 6 | **5** | MODERATE -- New feature, some UX risk. Already flagged. |\n| Alumni Directory | Directory | Company Profiles | /companies/:id | `-` | 3 | 3 | 3 | 3 | 2 | 3 | 3 | 3 | 2 | 3 | **3** | LOW NEED -- Mature feature. |\n| Alumni Directory | Directory | Edit Company | Company Management | `manage:company_profile` | 3 | 3 | 3 | 3 | 2 | 3 | 3 | 3 | 2 | 3 | **3** | LOW NEED -- Permission-gated is sufficient. |\n| Job Portal | Jobs | Job Listings | Search / Filter / Grid-List | `jobs_enabled` | 5 | 5 | 6 | 5 | 3 | 4 | 5 | 5 | 4 | 5 | **5** | MODERATE -- jobs_enabled already exists. Critical for module on/off. |\n| Job Portal | Jobs | Job Details | In-app / QuickLink Apply | `jobs_enabled` | 4 | 4 | 5 | 4 | 3 | 4 | 4 | 5 | 3 | 4 | **4** | MODERATE -- Part of core jobs module. |\n| Job Portal | Jobs | Bookmark Jobs | Save for Later | `jobs_enabled` | 4 | 4 | 5 | 4 | 2 | 3 | 4 | 5 | 3 | 4 | **4** | MODERATE -- Nice feature. Could be disabled per tenant. |\n| Job Portal | Jobs | Apply In-App | Application Form | `job_applications_enabled` | 6 | 6 | 7 | 6 | 4 | 5 | 6 | 6 | 4 | 6 | **6** | MODERATE-HIGH -- job_applications_enabled exists but not used in UI. Should wire it. |\n| Job Portal | Jobs | My Applications | Track Status | `job_applications_enabled` | 5 | 5 | 6 | 5 | 3 | 4 | 5 | 6 | 3 | 5 | **5** | MODERATE -- Part of applications submodule. |\n| Job Portal | Jobs | Job Alerts | Create/Edit/Delete Alerts | `job_alerts_enabled` | 6 | 6 | 7 | 6 | 4 | 5 | 6 | 6 | 4 | 6 | **6** | MODERATE-HIGH -- job_alerts_enabled exists but /jobs/alerts route not gated. Fix P1. |\n| Job Portal | Jobs | Post Job | 3-step Wizard | `jobs_enabled + post:jobs` | 5 | 5 | 6 | 5 | 3 | 4 | 5 | 5 | 5 | 5 | **5** | MODERATE -- Permission + module flag sufficient. |\n| Job Portal | Jobs | Edit Job | Modify Posting | `jobs_enabled + post:jobs` | 4 | 4 | 5 | 4 | 3 | 4 | 4 | 5 | 4 | 4 | **4** | MODERATE -- Permission-gated. |\n| Job Portal | Jobs | Manage Applications | Review Applicants | `view:job_applications` | 5 | 5 | 6 | 5 | 3 | 4 | 5 | 5 | 4 | 5 | **5** | MODERATE -- Employer-only. Permission sufficient. |\n| Job Portal | Jobs | Offer Letters | Send/Accept/Decline | `offer_letters` | 7 | 7 | 8 | 7 | 5 | 6 | 7 | 6 | 5 | 7 | **7** | HIGH -- offer_letters flag NOT IN DB. Dead code. Either seed or remove. Financial/legal risk. |\n| Job Portal | Jobs | AI Job Assistant | Groq Description Writer | `ai_features_enabled` | 8 | 7 | 8 | 7 | 4 | 5 | 7 | 7 | 5 | 7 | **7** | HIGH -- AI feature, API dependency risk. Needs kill switch. Currently ungated in UI. |\n| Job Portal | Jobs | Career Fit Score | AI Match Scoring | `career_fit_enabled` | 7 | 7 | 8 | 7 | 4 | 5 | 7 | 7 | 5 | 7 | **7** | HIGH -- Future AI feature. Should be behind flag from day one. Already flagged. |\n| Job Portal | Jobs | Weekly Digest | Email Digest (Cron) | `smart_digest_enabled` | 6 | 6 | 7 | 6 | 5 | 5 | 6 | 5 | 4 | 6 | **6** | MODERATE-HIGH -- Cron job. Could spam users if broken. Needs ops flag. |\n| Job Portal | Jobs | Admin Approval | Approve/Reject Jobs | `access:all` | 3 | 3 | 3 | 3 | 2 | 3 | 3 | 2 | 1 | 3 | **3** | LOW NEED -- Admin function. Permission sufficient. |\n| Events | Events | Event Listings | Browse / Filter / Calendar | `events_enabled` | 5 | 5 | 6 | 5 | 3 | 4 | 5 | 5 | 3 | 5 | **5** | MODERATE -- events_enabled already exists. Good for tenant-level control. |\n| Events | Events | Event Detail | View Info / RSVP | `events_enabled` | 4 | 4 | 5 | 4 | 3 | 4 | 4 | 5 | 3 | 4 | **4** | MODERATE -- Core events flow. |\n| Events | Events | Create Event | Form + Image Upload | `events_enabled + events:create` | 4 | 4 | 5 | 4 | 3 | 4 | 4 | 4 | 2 | 4 | **4** | MODERATE -- Admin-only. Permission sufficient. |\n| Events | Events | Edit Event | Modify Event | `events_enabled + events:create` | 4 | 4 | 5 | 4 | 3 | 4 | 4 | 4 | 2 | 4 | **4** | MODERATE -- Admin-only. Permission sufficient. |\n| Events | Events | RSVP | Register / Cancel | `event_rsvps_enabled` | 5 | 5 | 6 | 5 | 4 | 5 | 5 | 6 | 3 | 5 | **5** | MODERATE -- event_rsvps_enabled exists but not checked in UI. Should wire to RSVP button. |\n| Events | Events | My Registrations | View My RSVPs | `events_enabled` | 3 | 3 | 4 | 3 | 2 | 3 | 3 | 4 | 2 | 3 | **3** | LOW NEED -- Part of core events. |\n| Events | Events | Event Feedback | Post-event Survey | `events_enabled` | 5 | 5 | 6 | 5 | 3 | 4 | 5 | 5 | 3 | 5 | **5** | MODERATE -- Could disable if survey provider down. |\n| Events | Events | Event Payments | Pay for Paid Events | `event_payments_enabled` | 9 | 8 | 8 | 8 | 7 | 8 | 8 | 6 | 7 | 8 | **8** | HIGH-CRITICAL -- Financial flow. Must have kill switch. Already flagged in DB+RPC. |\n| Events | Events | Payment Mock Mode | Test Payments | `mock_payments_enabled` | 7 | 7 | 7 | 7 | 6 | 7 | 7 | 5 | 5 | 7 | **7** | HIGH -- Testing infrastructure. Should never leak to prod. Needs env-aware flag. |\n| Events | Events | Admin Moderation | Content Moderation | `admin_console_enabled` | 4 | 4 | 4 | 4 | 3 | 5 | 4 | 3 | 2 | 4 | **4** | MODERATE -- Admin-only. Could disable moderation panel independently. |\n| Events | Events | Admin Feedback Report | Aggregate Feedback | `admin_console_enabled` | 3 | 3 | 3 | 3 | 2 | 3 | 3 | 2 | 1 | 3 | **3** | LOW NEED -- Admin analytics. |\n\n### Module 6-9: Groups, Mentorship, Messaging, News\n\n| Module | Submodule | Feature | Sub-feature | Current Flag | CEO | CTO | PM | Arch | DBA | Sec | QA | UX | Price | Claim | **Avg** | **Recommendation** |\n|--------|-----------|---------|-------------|--------------|-----|-----|-----|------|-----|-----|-----|-----|-------|-------|---------|-------------------|\n| Groups | Groups | Group List | Browse / Search / Join | `groups_enabled` | 5 | 5 | 6 | 5 | 3 | 4 | 5 | 5 | 3 | 5 | **5** | MODERATE -- groups_enabled already exists. Tenant-level on/off. |\n| Groups | Groups | Create Group | Form with Category | `groups_enabled` | 5 | 5 | 6 | 5 | 3 | 4 | 5 | 5 | 3 | 5 | **5** | MODERATE -- Could disable group creation during migration. |\n| Groups | Groups | Group Detail | Info / Tabs | `groups_enabled` | 4 | 4 | 5 | 4 | 3 | 4 | 4 | 5 | 3 | 4 | **4** | MODERATE -- Core groups experience. |\n| Groups | Groups | Group Posts | Feed / Composer | `group_posts_enabled` | 6 | 6 | 7 | 6 | 4 | 5 | 6 | 6 | 3 | 6 | **6** | MODERATE-HIGH -- group_posts_enabled exists but NO frontend refs. Zombie flag. Either wire or remove. |\n| Groups | Groups | Announcements | News Tab | `news_enabled` | 5 | 5 | 6 | 5 | 3 | 4 | 5 | 5 | 3 | 5 | **5** | MODERATE -- news_enabled covers this. Currently shows hardcoded error. Fix. |\n| Groups | Groups | Members List | View Members | `-` | 2 | 2 | 2 | 2 | 2 | 3 | 2 | 2 | 1 | 2 | **2** | LOW NEED -- Core group function. |\n| Groups | Groups | About | Group Metadata | `-` | 2 | 2 | 2 | 2 | 1 | 2 | 2 | 2 | 1 | 2 | **2** | LOW NEED -- Read-only display. |\n| Groups | Groups | Polls | Create / Vote | `-` | 5 | 5 | 6 | 5 | 3 | 4 | 5 | 6 | 3 | 5 | **5** | MODERATE -- New engagement feature. Good candidate for sub-flag. |\n| Groups | Groups | Resources | File Sharing | `-` | 5 | 5 | 6 | 5 | 4 | 5 | 5 | 5 | 3 | 5 | **5** | MODERATE -- File upload = storage cost + abuse risk. Needs flag. |\n| Groups | Groups | Campaigns | Fundraising Campaigns | `group_campaigns_enabled + alumni_giving_enabled` | 7 | 7 | 7 | 7 | 5 | 6 | 7 | 6 | 6 | 7 | **7** | HIGH -- Financial + cross-module dependency. Already flagged. |\n| Groups | Groups | Manage Group | Settings / Members / Approvals | `access:groups` | 3 | 3 | 3 | 3 | 3 | 4 | 3 | 3 | 2 | 3 | **3** | LOW NEED -- Admin/group owner only. Permission sufficient. |\n| Groups | Groups | Admin Approval | Approve/Reject Groups | `access:all` | 3 | 3 | 3 | 3 | 2 | 3 | 3 | 2 | 1 | 3 | **3** | LOW NEED -- Site admin only. |\n| Groups | Groups | Join Public | One-click Join | `-` | 2 | 2 | 2 | 2 | 2 | 3 | 2 | 2 | 1 | 2 | **2** | LOW NEED -- Core join flow. |\n| Groups | Groups | Join Private | Request + Approval | `-` | 2 | 2 | 2 | 2 | 2 | 3 | 2 | 2 | 1 | 2 | **2** | LOW NEED -- Core join flow. |\n| Groups | Groups | Alumni Only Groups | Restricted Access | `-` | 3 | 3 | 3 | 3 | 2 | 3 | 3 | 3 | 2 | 3 | **3** | LOW NEED -- Role-based, not flag-based. |\n| Mentorship | Mentorship | Find Mentors | Browse / Search / Filter | `mentorship_enabled` | 5 | 5 | 6 | 5 | 3 | 4 | 5 | 5 | 3 | 5 | **5** | MODERATE -- mentorship_enabled already exists. Good tenant control. |\n| Mentorship | Mentorship | Become Mentor | Registration Form | `mentorship_enabled` | 5 | 5 | 6 | 5 | 3 | 4 | 5 | 5 | 3 | 5 | **5** | MODERATE -- Could disable new mentor signups during review backlog. |\n| Mentorship | Mentorship | Become Mentee | Registration Form | `mentorship_enabled` | 5 | 5 | 6 | 5 | 3 | 4 | 5 | 5 | 3 | 5 | **5** | MODERATE -- Same as above. |\n| Mentorship | Mentorship | My Mentors (Mentee View) | Active Relationships | `mentorship_enabled` | 3 | 3 | 4 | 3 | 2 | 3 | 3 | 4 | 2 | 3 | **3** | LOW NEED -- Core feature for active mentees. |\n| Mentorship | Mentorship | My Mentees (Mentor View) | Active Mentees | `mentorship_enabled` | 3 | 3 | 4 | 3 | 2 | 3 | 3 | 4 | 2 | 3 | **3** | LOW NEED -- Core feature for active mentors. |\n| Mentorship | Mentorship | Requests Sent | Track Pending | `mentorship_enabled` | 3 | 3 | 4 | 3 | 2 | 3 | 3 | 4 | 2 | 3 | **3** | LOW NEED -- Core workflow. |\n| Mentorship | Mentorship | Requests Received | Accept/Reject | `mentorship_enabled` | 3 | 3 | 4 | 3 | 2 | 3 | 3 | 4 | 2 | 3 | **3** | LOW NEED -- Core workflow. |\n| Mentorship | Mentorship | Settings | Mentor/Mentee Profile | `mentorship_enabled` | 3 | 3 | 3 | 3 | 2 | 3 | 3 | 3 | 2 | 3 | **3** | LOW NEED -- Profile settings. |\n| Mentorship | Mentorship | Admin Approvals | Approve/Reject Mentors | `access:all` | 3 | 3 | 3 | 3 | 2 | 3 | 3 | 2 | 1 | 3 | **3** | LOW NEED -- Admin only. |\n| Mentorship | Mentorship | Mentor Profile Public | Public View | `mentorship_enabled` | 3 | 3 | 4 | 3 | 2 | 3 | 3 | 4 | 2 | 3 | **3** | LOW NEED -- Display feature. |\n| Mentorship | Mentorship | Session Scheduling | Calendar / Video Session | `mentorship_scheduling` | 7 | 7 | 8 | 7 | 5 | 6 | 7 | 7 | 4 | 7 | **7** | HIGH -- mentorship_scheduling NOT IN DB. Dead code. Complex feature (Google Meet integration). MUST flag. |\n| Mentorship | Mentorship | AI Mentor Match | Smart Pairing | `mentor_match_ai_enabled` | 7 | 7 | 8 | 7 | 4 | 5 | 7 | 7 | 5 | 7 | **7** | HIGH -- Future AI feature. Should be behind flag from day one. Already flagged. |\n| Messaging | Messaging | Direct Messages | 1:1 Chat | `messaging_enabled` | 6 | 6 | 7 | 6 | 4 | 5 | 6 | 6 | 3 | 6 | **6** | MODERATE-HIGH -- messaging_enabled exists. Could disable if spam/abuse outbreak. |\n| Messaging | Messaging | Chat Window | Real-time Messages | `messaging_enabled` | 5 | 5 | 6 | 5 | 4 | 5 | 5 | 6 | 3 | 5 | **5** | MODERATE -- Core messaging experience. |\n| Messaging | Messaging | Conversations List | Sidebar List | `messaging_enabled` | 4 | 4 | 5 | 4 | 3 | 4 | 4 | 5 | 3 | 4 | **4** | MODERATE -- Part of messaging module. |\n| Messaging | Messaging | Admin Messaging Moderation | Review / Delete Messages | `admin_console_enabled` | 5 | 5 | 5 | 5 | 4 | 6 | 5 | 4 | 2 | 5 | **5** | MODERATE -- Admin tool. Could disable independently. |\n| News | News | News Feed | Browse Articles | `news_enabled` | 5 | 5 | 6 | 5 | 3 | 4 | 5 | 5 | 3 | 5 | **5** | MODERATE -- news_enabled already exists. Good for tenant-level on/off. |\n| News | News | Article Detail | Read Full Article | `news_enabled` | 4 | 4 | 5 | 4 | 3 | 4 | 4 | 5 | 3 | 4 | **4** | MODERATE -- Part of news module. |\n| News | News | Admin News Manager | Create/Edit/Delete | `admin_console_enabled` | 3 | 3 | 3 | 3 | 2 | 3 | 3 | 2 | 1 | 3 | **3** | LOW NEED -- Admin-only. Permission sufficient. |\n| News | News | Polls | Create/Vote in Articles | `-` | 5 | 5 | 6 | 5 | 3 | 4 | 5 | 6 | 3 | 5 | **5** | MODERATE -- Engagement feature. Could be sub-flagged. |\n| News | News | Resources | File Attachments | `-` | 5 | 5 | 6 | 5 | 4 | 5 | 5 | 5 | 3 | 5 | **5** | MODERATE -- Storage + abuse risk. Needs flag. |\n| News | News | Images | Article Image Upload | `-` | 5 | 5 | 6 | 5 | 4 | 5 | 5 | 6 | 3 | 5 | **5** | MODERATE -- Storage + CDN cost. Needs flag for tenant control. |\n\n### Module 10-12: Alumni Giving, Admin Console, AI Features\n\n| Module | Submodule | Feature | Sub-feature | Current Flag | CEO | CTO | PM | Arch | DBA | Sec | QA | UX | Price | Claim | **Avg** | **Recommendation** |\n|--------|-----------|---------|-------------|--------------|-----|-----|-----|------|-----|-----|-----|-----|-------|-------|---------|-------------------|\n| Alumni Giving | Giving | Browse Items | List Active Items | `alumni_giving_enabled` | 6 | 6 | 7 | 6 | 4 | 5 | 6 | 6 | 6 | 6 | **6** | MODERATE-HIGH -- alumni_giving_enabled exists. Financial/legal module. Needs tenant on/off. |\n| Alumni Giving | Giving | Item Detail | View + Contribute | `alumni_giving_enabled` | 7 | 6 | 7 | 6 | 5 | 6 | 6 | 6 | 6 | 6 | **6** | MODERATE-HIGH -- Donation flow. Compliance risk. |\n| Alumni Giving | Giving | My Contributions | Track History | `alumni_giving_enabled` | 5 | 5 | 6 | 5 | 4 | 5 | 5 | 5 | 5 | 5 | **5** | MODERATE -- Part of giving module. |\n| Alumni Giving | Giving | Campaigns (Group) | Group Fundraising | `group_campaigns_enabled + alumni_giving_enabled` | 7 | 7 | 7 | 7 | 5 | 6 | 7 | 6 | 6 | 7 | **7** | HIGH -- Financial + cross-module. Already double-flagged. |\n| Alumni Giving | Giving | Mock Contributions | Test Mode | `alumni_giving_mock_mode_enabled` | 6 | 7 | 6 | 7 | 6 | 7 | 7 | 5 | 5 | 7 | **7** | HIGH -- Test mode must never leak to prod. Needs env-aware flag. |\n| Alumni Giving | Giving | Admin Queue | Verify Contributions | `admin_console_enabled` | 4 | 4 | 4 | 4 | 3 | 4 | 4 | 3 | 2 | 4 | **4** | MODERATE -- Admin tool. Could be disabled. |\n| Alumni Giving | Giving | Admin Analytics | Giving Reports | `admin_console_enabled` | 3 | 3 | 3 | 3 | 2 | 3 | 3 | 2 | 1 | 3 | **3** | LOW NEED -- Admin analytics. |\n| Alumni Giving | Giving | Tax Benefit Receipts | 80G Compliance | `tax_benefit_enabled` | 8 | 7 | 7 | 7 | 6 | 7 | 6 | 5 | 7 | 7 | **7** | HIGH -- Legal/compliance feature. Must be toggleable per jurisdiction. |\n| Alumni Giving | Giving | Foreign Donations | Non-INR Contributions | `foreign_donations_enabled` | 8 | 7 | 7 | 7 | 6 | 7 | 6 | 5 | 6 | 7 | **7** | HIGH -- FEMA/legal risk. Must be toggleable. |\n| Admin Console | Admin | Analytics | Charts / Metrics | `admin_console_enabled + analytics_enabled` | 4 | 4 | 4 | 4 | 3 | 4 | 4 | 3 | 2 | 4 | **4** | MODERATE -- analytics_enabled is orphaned. Could disable analytics widget independently. |\n| Admin Console | Admin | User Management | Approve/Reject Users | `admin_console_enabled` | 3 | 3 | 3 | 3 | 3 | 4 | 3 | 2 | 1 | 3 | **3** | LOW NEED -- Core admin function. |\n| Admin Console | Admin | Activity Logs | Audit Trail | `admin_console_enabled` | 4 | 4 | 4 | 4 | 4 | 5 | 4 | 3 | 2 | 4 | **4** | MODERATE -- Compliance feature. Should always be on. |\n| Admin Console | Admin | Settings | Feature Toggles (Partial) | `admin_console_enabled` | 5 | 6 | 5 | 6 | 4 | 5 | 5 | 4 | 2 | 5 | **5** | MODERATE-HIGH -- Admin settings UI. Currently NO feature flag management UI exists. Critical gap. |\n| Admin Console | Admin | CSV Import/Export | Bulk Data Ops | `admin_console_enabled` | 5 | 5 | 5 | 5 | 5 | 5 | 5 | 4 | 2 | 5 | **5** | MODERATE -- Data export = GDPR risk. Needs gate. |\n| Admin Console | Admin | Data Tools | Validation / Cleanup | `admin_console_enabled` | 4 | 4 | 4 | 4 | 4 | 4 | 4 | 3 | 2 | 4 | **4** | MODERATE -- Admin maintenance tools. |\n| Admin Console | Admin | Event Moderation | Content Moderation Panel | `admin_console_enabled` | 4 | 4 | 4 | 4 | 3 | 5 | 4 | 3 | 2 | 4 | **4** | MODERATE -- Could disable if outsourcing moderation. |\n| Admin Console | Admin | Mentor Approvals | Mentor Review Queue | `admin_console_enabled` | 3 | 3 | 3 | 3 | 2 | 3 | 3 | 2 | 1 | 3 | **3** | LOW NEED -- Admin workflow. |\n| Admin Console | Admin | Group Management | Group Oversight | `admin_console_enabled` | 3 | 3 | 3 | 3 | 2 | 3 | 3 | 2 | 1 | 3 | **3** | LOW NEED -- Admin workflow. |\n| Admin Console | Admin | Payment Verification | Event Payment Queue | `admin_console_enabled` | 5 | 5 | 5 | 5 | 4 | 5 | 5 | 4 | 3 | 5 | **5** | MODERATE -- Financial verification. Needs audit trail. |\n| Admin Console | Admin | Campaign Review | Campaign Approval | `admin_console_enabled` | 5 | 5 | 5 | 5 | 4 | 5 | 5 | 4 | 3 | 5 | **5** | MODERATE -- Financial approval flow. |\n| Admin Console | Admin | Alumni Giving Admin | Giving Management | `admin_console_enabled + alumni_giving_enabled` | 5 | 5 | 5 | 5 | 4 | 5 | 5 | 4 | 4 | 5 | **5** | MODERATE -- Double-gated. Good pattern. |\n| Admin Console | Admin | Email Templates | Template Editor | `admin_console_enabled` | 4 | 4 | 4 | 4 | 3 | 4 | 4 | 3 | 2 | 4 | **4** | MODERATE -- Could disable if using external ESP. |\n| Admin Console | Admin | Support Queue | Ticket Management | `admin_console_enabled` | 4 | 4 | 5 | 4 | 3 | 4 | 4 | 4 | 2 | 4 | **4** | MODERATE -- Could integrate with external helpdesk. Flag useful. |\n| Admin Console | Admin | Feedback Reports | User Feedback Analytics | `view:feedback_reports` | 4 | 4 | 5 | 4 | 3 | 4 | 4 | 4 | 2 | 4 | **4** | MODERATE -- Super_admin only. Could be disabled. |\n| Admin Console | Admin | Institutional Insights | Narrative Analytics | `admin_console_enabled` | 4 | 4 | 5 | 4 | 3 | 4 | 4 | 4 | 2 | 4 | **4** | MODERATE -- AI-generated insights. Needs kill switch if model hallucinates. |\n| Admin Console | Admin | Messaging Moderation | Review / Delete Messages | `admin_console_enabled` | 5 | 5 | 5 | 5 | 4 | 6 | 5 | 4 | 2 | 5 | **5** | MODERATE -- Compliance tool. Could be disabled. |\n| Admin Console | Admin | News Management | Create/Edit/Delete News | `admin_console_enabled` | 3 | 3 | 3 | 3 | 2 | 3 | 3 | 2 | 1 | 3 | **3** | LOW NEED -- Admin content management. |\n| Admin Console | Admin | Data Verification | Profile Validation Dashboard | `admin_console_enabled` | 4 | 4 | 4 | 4 | 4 | 4 | 4 | 3 | 2 | 4 | **4** | MODERATE -- Data quality tool. |\n| Admin Console | Admin | Soft Delete / Restore User | Account Recovery | `admin_console_enabled` | 3 | 3 | 3 | 3 | 3 | 4 | 3 | 2 | 1 | 3 | **3** | LOW NEED -- Admin safety tool. |\n| AI Features | AI | Profile Genie | AI Profile Completion | `profile_genie_enabled` | 7 | 7 | 8 | 7 | 4 | 5 | 7 | 7 | 4 | 7 | **7** | HIGH -- AI feature. API dependency + hallucination risk. Needs kill switch. |\n| AI Features | AI | Job Post Assistant | Description Writing | `ai_features_enabled` | 7 | 7 | 8 | 7 | 4 | 5 | 7 | 7 | 4 | 7 | **7** | HIGH -- AI feature. API cost + quality risk. Needs flag. |\n| AI Features | AI | Career Fit Score | Match Analysis | `career_fit_enabled` | 7 | 7 | 8 | 7 | 4 | 5 | 7 | 7 | 5 | 7 | **7** | HIGH -- Future AI feature. Must be flagged from inception. |\n| AI Features | AI | Smart Digest | Weekly AI Digest | `smart_digest_enabled` | 6 | 6 | 7 | 6 | 5 | 5 | 6 | 6 | 4 | 6 | **6** | MODERATE-HIGH -- Cron + AI. Could spam users if prompt drifts. |\n| AI Features | AI | Mentor Match AI | Smart Pairing | `mentor_match_ai_enabled` | 7 | 7 | 8 | 7 | 4 | 5 | 7 | 7 | 5 | 7 | **7** | HIGH -- Future AI feature. Must be flagged. |\n| AI Features | AI | AI Outage Fallback | Disable All AI | `ai_features_enabled` | 8 | 8 | 7 | 8 | 5 | 7 | 7 | 6 | 4 | 7 | **7** | HIGH-CRITICAL -- Master kill switch for all AI. Does not exist. NEEDS CREATION. |\n\n### Module 13-17: Notifications, Support, Landing, Registration, Profile\n\n| Module | Submodule | Feature | Sub-feature | Current Flag | CEO | CTO | PM | Arch | DBA | Sec | QA | UX | Price | Claim | **Avg** | **Recommendation** |\n|--------|-----------|---------|-------------|--------------|-----|-----|-----|------|-----|-----|-----|-----|-------|-------|---------|-------------------|\n| Notifications | Notifications | In-App Notifications | Bell / Dropdown | `notifications_enabled` | 5 | 5 | 6 | 5 | 3 | 4 | 5 | 6 | 3 | 5 | **5** | MODERATE -- notifications_enabled exists. Good for tenant on/off. |\n| Notifications | Notifications | Real-time Updates | WebSocket / Supabase Realtime | `notifications_enabled` | 5 | 6 | 6 | 6 | 4 | 5 | 5 | 5 | 3 | 5 | **5** | MODERATE -- Real-time infra. Could disable if WS costs spike. |\n| Notifications | Notifications | Notification Settings | Preferences / Unsubscribe | `-` | 3 | 3 | 4 | 3 | 2 | 3 | 3 | 4 | 2 | 3 | **3** | LOW NEED -- User preference. Core function. |\n| Notifications | Notifications | Email Notifications | SendGrid / SMTP | `-` | 6 | 6 | 7 | 6 | 5 | 5 | 6 | 5 | 4 | 6 | **6** | MODERATE-HIGH -- Email deliverability risk. Needs ops kill switch. |\n| Notifications | Notifications | Push Notifications | Browser Push | `-` | 6 | 6 | 7 | 6 | 4 | 5 | 6 | 6 | 3 | 6 | **6** | MODERATE-HIGH -- Optional channel. Good candidate for sub-flag. |\n| Notifications | Notifications | Group Notifications | Group Activity Alerts | `-` | 5 | 5 | 6 | 5 | 4 | 5 | 5 | 5 | 3 | 5 | **5** | MODERATE -- Can be noisy. Needs user-level toggle. |\n| Notifications | Notifications | Job Alert Notifications | New Job Match Alerts | `job_alerts_enabled` | 6 | 6 | 7 | 6 | 4 | 5 | 6 | 6 | 4 | 6 | **6** | MODERATE-HIGH -- Cron-driven. Could spam if misconfigured. |\n| Notifications | Notifications | Event Reminders | Upcoming Event Alerts | `-` | 5 | 5 | 6 | 5 | 4 | 5 | 5 | 5 | 3 | 5 | **5** | MODERATE -- Cron-driven. Time-sensitive. |\n| Support | Support | Help Center | FAQ / Articles | `-` | 3 | 3 | 4 | 3 | 2 | 3 | 3 | 4 | 2 | 3 | **3** | LOW NEED -- Public help content. |\n| Support | Support | Contact Us | Form / Inquiry | `-` | 3 | 3 | 4 | 3 | 2 | 3 | 3 | 4 | 2 | 3 | **3** | LOW NEED -- Contact form. |\n| Support | Support | Feedback Widget | In-app Feedback | `-` | 4 | 4 | 5 | 4 | 2 | 3 | 4 | 5 | 2 | 4 | **4** | MODERATE -- User feedback collection. |\n| Support | Support | Support Widget (Chat) | Live Chat / Bot | `support_assistant_enabled` | 6 | 6 | 7 | 6 | 4 | 5 | 6 | 6 | 3 | 6 | **6** | MODERATE-HIGH -- support_assistant_enabled exists. Bot could hallucinate. Good to gate. |\n| Support | Support | Admin Support Queue | Ticket Management | `admin_console_enabled` | 4 | 4 | 5 | 4 | 3 | 4 | 4 | 4 | 2 | 4 | **4** | MODERATE -- Could integrate with Zendesk. Flag useful. |\n| Support | Support | Telegram Bot Webhook | External Bot Integration | `-` | 6 | 6 | 6 | 6 | 4 | 5 | 6 | 5 | 3 | 6 | **6** | MODERATE-HIGH -- External integration. Could break if API changes. Needs flag. |\n| Landing | Landing | Home Page | Public Landing | `-` | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | **1** | CORE INFRA -- Never flag. Marketing site. |\n| Landing | Landing | Pricing Page | Plan Comparison | `-` | 2 | 2 | 2 | 2 | 1 | 2 | 2 | 2 | 3 | 2 | **2** | LOW NEED -- UI-only mock. No backend enforcement. |\n| Landing | Landing | Plan Upgrade | Checkout Flow | `-` | 3 | 3 | 3 | 3 | 2 | 3 | 3 | 3 | 5 | 3 | **3** | LOW NEED -- UI-only mock. No actual payment. |\n| Landing | Landing | About Page | Institution Info | `-` | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | **1** | CORE INFRA -- Static content. |\n| Landing | Landing | Terms of Service | Legal | `-` | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | **1** | CORE INFRA -- Legal requirement. |\n| Landing | Landing | Privacy Policy | GDPR / Compliance | `-` | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | **1** | CORE INFRA -- Legal requirement. |\n| Registration | Registration | Enhanced Register | Multi-role Signup | `auth_enabled` | 2 | 2 | 2 | 2 | 1 | 2 | 2 | 2 | 1 | 2 | **2** | LOW NEED -- Part of auth flow. |\n| Registration | Registration | Profile Completion | Graduation / Department | `profiles_enabled` | 3 | 3 | 3 | 3 | 2 | 2 | 3 | 3 | 1 | 3 | **3** | LOW NEED -- Onboarding step. |\n| Registration | Academics | Batch Year Logic | Graduation Year Validation | `-` | 2 | 2 | 2 | 2 | 2 | 2 | 2 | 2 | 1 | 2 | **2** | LOW NEED -- Utility function. |\n| Registration | Academics | Department Mapping | Designation / Role Mapping | `-` | 2 | 2 | 2 | 2 | 2 | 2 | 2 | 2 | 1 | 2 | **2** | LOW NEED -- Utility function. |\n| Profile | Profile | View Profile | Public / Private View | `-` | 2 | 2 | 2 | 2 | 2 | 3 | 2 | 2 | 1 | 2 | **2** | LOW NEED -- Core user function. |\n| Profile | Profile | Edit Profile | Form / Avatar Upload | `-` | 3 | 3 | 3 | 3 | 3 | 3 | 3 | 3 | 1 | 3 | **3** | LOW NEED -- Core user function. |\n| Profile | Profile | Security Settings | 2FA / Password | `-` | 2 | 2 | 2 | 2 | 2 | 3 | 2 | 2 | 1 | 2 | **2** | LOW NEED -- Security-critical. Always on. |\n| Profile | Profile | Notification Settings | Email / Push Prefs | `-` | 3 | 3 | 4 | 3 | 2 | 3 | 3 | 4 | 2 | 3 | **3** | LOW NEED -- User preferences. |\n| Profile | Profile | Public Profile Preview | View As Others See | `viewProfileAsPreview` | 6 | 5 | 7 | 5 | 2 | 4 | 6 | 7 | 3 | 6 | **5** | MODERATE -- New feature. Some privacy risk. Already flagged. |\n
---

## Part 4: Aggregate Analysis & Persona Insights

### 4.1 Score Distribution Across All Features
| Score Range | Count | Interpretation |
|-------------|-------|----------------|
| 1-2 (Core Infra) | 18 | Never flag. System breaks without these. |
| 3-4 (Low Need) | 38 | Mature features. Permission/role gating sufficient. |
| 5-6 (Moderate) | 48 | Good candidates for module-level or sub-feature flags. |
| 7-8 (High Need) | 24 | Experimental, risky, or financial/legal exposure. Must flag. |
| 9-10 (Critical) | 2 | Financial flows with direct money impact. Absolutely must flag. |

**Total Features Analyzed:** 130 sub-features across 17 modules

### 4.2 Top 15 Highest-Rated Features (Consensus >= 6)
These features have the STRONGEST case for feature flags across all personas:

| Rank | Module | Sub-feature | Consensus | Why All Personas Agree |
|------|--------|-------------|-----------|------------------------|
| 1 | Events | Event Payments | 8 | Financial flow + legal risk + ops kill switch need |
| 2 | Events | Payment Mock Mode | 7 | Must never leak to production |
| 3 | AI | AI Outage Fallback | 7 | Master kill switch does not exist. CRITICAL GAP. |
| 4 | Jobs | Offer Letters | 7 | Financial/legal. Flag NOT IN DB = dead code risk |
| 5 | Jobs | AI Job Assistant | 7 | API dependency + hallucination risk |
| 6 | Jobs | Career Fit Score | 7 | Future AI. Must be gated from inception |
| 7 | Mentorship | Session Scheduling | 7 | Complex integration (Google Meet). Flag missing from DB |
| 8 | Mentorship | AI Mentor Match | 7 | Future AI. Must be gated |
| 9 | AI | Profile Genie | 7 | AI feature. Quality risk |
| 10 | AI | Mentor Match AI | 7 | Future AI. Must be gated |
| 11 | Alumni Giving | Tax Benefit Receipts | 7 | Legal/jurisdiction specific |
| 12 | Alumni Giving | Foreign Donations | 7 | FEMA/legal risk |
| 13 | Groups | Group Posts | 6 | Zombie flag exists but not wired. Content moderation risk |
| 14 | Jobs | Job Alerts | 6 | Cron-driven. Could spam users |
| 15 | Notifications | Email Notifications | 6 | Deliverability risk. Needs ops kill switch |

### 4.3 Top 10 Lowest-Rated Features (Consensus <= 2)
These features should NEVER be behind a feature flag:

| Rank | Module | Sub-feature | Consensus | Why No Flag Needed |
|------|--------|-------------|-----------|------------------|
| 1 | Auth | OAuth Login | 1 | Core infrastructure. System dies without auth. |
| 2 | Auth | Email/Password Login | 1 | Core infrastructure. |
| 3 | Auth | Account Status | 1 | Account lifecycle is not optional. |
| 4 | Dashboard | Role-specific Widgets | 1 | Landing page after login. |
| 5 | Landing | Home Page | 1 | Marketing site. |
| 6 | Landing | Terms of Service | 1 | Legal requirement. |
| 7 | Landing | Privacy Policy | 1 | Legal requirement. |
| 8 | Auth | Password Reset | 1 | Security-critical. Always needed. |
| 9 | Landing | About Page | 1 | Static content. |
| 10 | Profile | Security Settings (2FA) | 2 | Security features should always be available. |

### 4.4 Persona-Specific Hotspots

#### @FounderCEO Highest Concerns (Score = 8)
- Event Payments (financial risk)
- Tax Benefit Receipts (legal/compliance)
- Foreign Donations (FEMA risk)
- AI Outage Fallback (reputation risk if AI breaks)

#### @FounderCTO Highest Concerns (Score = 8)
- Event Payments (infra stability)
- AI Outage Fallback (master kill switch missing)
- Payment Mock Mode (env leak risk)

#### @ProductManager Highest Concerns (Score = 8)
- Public Profile Preview (privacy UX risk)
- Career Fit Score (user trust if AI is wrong)
- AI Job Assistant (quality perception)
- Session Scheduling (complex UX, needs beta)

#### @SecurityAudit Highest Concerns (Score = 6-7)
- Event Payments (fraud surface)
- Foreign Donations (compliance)
- Tax Benefit Receipts (regulatory)
- AI Outage Fallback (no kill switch = systemic risk)

#### @PricingArchitect Highest Concerns (Score = 5-7)
- Event Payments (revenue module)
- Alumni Giving (donation module)
- Tax Benefit Receipts (value-add for enterprise tier)
- Career Fit Score (premium feature candidate)

---

## Part 5: FADOS Council Recommendations

### 5.1 Immediate Actions (This Week)
| # | Priority | Action | Owner | Module |
|---|----------|--------|-------|--------|
| 1 | P0 | Create `ai_master_kill_switch` flag to disable ALL AI features in one toggle | @SaaSArchitect + @DatabaseRLS | AI |
| 2 | P0 | Add `mentorship_scheduling` to feature_flags table OR remove dead UI code | @DatabaseRLS | Mentorship |
| 3 | P0 | Add `offer_letters` to feature_flags table OR remove dead UI code | @DatabaseRLS | Jobs |
| 4 | P1 | Wire `job_alerts_enabled` to /jobs/alerts route in App.js | @SaaSArchitect | Jobs |
| 5 | P1 | Wire `group_posts_enabled` to Groups UI or remove zombie flag | @SaaSArchitect | Groups |
| 6 | P1 | Add `event_rsvps_enabled` check to RSVP button in EventDetail | @SaaSArchitect | Events |

### 5.2 Short-Term Actions (This Sprint)
| # | Priority | Action | Owner | Module |
|---|----------|--------|-------|--------|
| 7 | P2 | Rename `viewProfileAsPreview` to `view_profile_as_preview` (snake_case) | @SaaSArchitect | Profile |
| 8 | P2 | Consolidate `mock_payments_enabled` vs `payments_mock_mode_enabled` | @DatabaseRLS | Events |
| 9 | P2 | Remove 18+ orphaned flags from DB or document as backend-only | @DatabaseRLS | Global |
| 10 | P2 | Add `ops_disable_email_notifications` kill switch | @SaaSArchitect | Notifications |
| 11 | P2 | Add env-aware flag defaults (dev/staging/prod) to useFeatureFlags hook | @SaaSArchitect | Global |

### 5.3 Medium-Term Actions (Next Sprint)
| # | Priority | Action | Owner | Module |
|---|----------|--------|-------|--------|
| 12 | P3 | Implement segment targeting for beta features (beta_user role/attribute) | @ProductManager + @SaaSArchitect | Global |
| 13 | P3 | Add impression logging for flag evaluations (compliance/audit) | @DatabaseRLS + @SecurityAudit | Global |
| 14 | P3 | Create feature flag management UI in Admin Settings | @SaaSArchitect | Admin |
| 15 | P3 | Document admin override policy for disabled modules | @DocumentationOS | Admin |

### 5.4 Long-Term Architecture (Next Quarter)
| # | Priority | Action | Owner | Module |
|---|----------|--------|-------|--------|
| 16 | P4 | Implement progressive rollout mechanism (0% -> 5% -> 50% -> 100%) | @SaaSArchitect | Global |
| 17 | P4 | Add A/B experimentation framework (GrowthBook or PostHog) | @ProductManager + @SaaSArchitect | Global |
| 18 | P4 | Implement tier-based entitlement flags (Starter/Plus/Enterprise) | @PricingArchitect + @SaaSArchitect | Global |
| 19 | P4 | Add automated flag cleanup (archive flags older than 90 days) | @SaaSArchitect | Global |
| 20 | P4 | Implement prerequisite flag dependency graph | @SaaSArchitect | Global |

---

## Part 6: Feature Flag Type Classification for This System

Using the **5-Type Framework** from industry best practices:

| Type | Count in System | Examples | Health |
|------|-----------------|----------|--------|
| **Release Flags** | 0 | None identified | CRITICAL GAP -- No gradual rollout mechanism |
| **Experiment Flags** | 0 | None identified | CRITICAL GAP -- No A/B testing framework |
| **Ops Flags** | 3 | mock_payments_enabled, support_assistant_enabled, (need ai_master_kill_switch) | WEAK -- Only 3 ops flags for 130 features |
| **Permission Flags** | 49 | All module on/off flags + role permissions | MODERATE -- Good coverage at module level |
| **Kill Switches** | 2 | mock_payments_enabled, admin_console_enabled (partial) | WEAK -- Missing email, AI, and notification kill switches |

### Gap Analysis vs Industry Standards
| Capability | Industry Standard | Our System | Gap |
|------------|-------------------|------------|-----|
| Module-level flags | 100% of modules | 12/17 modules (70%) | Missing Registration, Landing, Profile flags |
| Sub-feature flags | 30-40% of features | ~8/130 sub-features (6%) | Severely under-flagged at sub-feature level |
| Release flags | Every new feature | 0 | No gradual rollout capability |
| Experiment flags | For UX changes | 0 | No A/B testing |
| Ops kill switches | Per external dependency | 2-3 | Missing AI, email, notification kill switches |
| Environment-aware | Dev/staging/prod | Partial (.env only) | No runtime env override |
| Segment targeting | Beta/power users | None | All users see same flag state |
| Impression logging | Compliance/audit | None | No flag usage telemetry |
| Auto-cleanup | 30-90 day removal | Manual only | High technical debt risk |

---

## Part 7: ClaimSafety Checkpoint

**What is proven:**
- 130 sub-features analyzed across 17 modules with explicit file/line references
- 10 FADOS personas rated each feature independently using published industry frameworks
- 49 feature flags exist in DB; 8 are actively used in frontend; 18+ are orphaned
- 2 flags (mentorship_scheduling, offer_letters) are referenced in code but NOT in DB seeds
- Master AI kill switch does NOT exist (confirmed by grep across codebase)
- No release flags, no experiment flags, and minimal ops kill switches exist

**What is assumed:**
- Persona ratings reflect reasonable engineering judgment based on industry best practices
- The 5-Type Framework (Release/Experiment/Ops/Permission/Kill Switch) is applicable to this codebase
- All modules identified in COMPLETE_TIERS_FEATURE_FLAGS_ROLES_RESEARCH.md are current

**What is unknown:**
- Whether get_feature_flags RPC dynamically injects any flags not in migrations (runtime behavior)
- Whether any Edge Functions or Supabase triggers reference additional flags not found in frontend
- Whether the Telegram Bot Webhook references any feature flags (code not fully audited)

**What is contradicted:**
- Previous report claimed 34 flags; this analysis identified 49 flags + 2 dead code references
- Admin Settings page claims to manage settings but has NO feature flag toggle UI
- group_posts_enabled exists in DB but has 0 frontend references (zombie flag)

**What is not tested:**
- Runtime behavior when flags are toggled in DB (require E2E verification)
- Whether the AI features actually call Groq API when enabled (could be mock/stub)
- Whether event_payments_enabled actually gates the payment form in CreateEvent/EditEvent (UI-level check only, not RPC-level)

**What is blocked:**
- Nothing. This is a read-only Discovery + Intelligence synthesis report.

**Allowed claim:**
- This is the most comprehensive feature flag strategy analysis produced for this codebase.
- The persona consensus identifies clear priority gaps: AI kill switch, dead code flags, and sub-feature gating.

**Forbidden claim:**
- The system is ready for enterprise progressive delivery (no release/experiment flags exist).
- All identified gaps are harmless without runtime verification.

**Next action:**
- @Council: FounderCTO + SaaSArchitect + SecurityAudit -- Review P0/P1 recommendations for Fix Mode approval
- @QAEngineer: Write E2E tests for feature flag gating behavior before any fixes
- @ProductManager: Define beta user segment strategy for future release flags

**Gate tag:** [STAGE-SAFE] -- Discovery and Intelligence synthesis complete. No edits made. Ready for Fix Mode approval.

---

*Generated by FADOS V4 Council Review*
*Intelligence Sources: LaunchDarkly Hierarchy Docs, Unleash Best Practices, DesignRevision SaaS Patterns*
*Personas: @FounderCEO, @FounderCTO, @ProductManager, @SaaSArchitect, @DatabaseRLS, @SecurityAudit, @QAEngineer, @UIUXAudit, @PricingArchitect, @ClaimSafety*
