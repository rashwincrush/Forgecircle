# Complete India Pricing, Tiering & Feature Manifest
## FADOS V4 Council: @PricingArchitect + @ProductManager + @SalesGTM + @SaaSArchitect + @FounderCEO + @ClaimSafety

**Date:** 2026-06-16
**Market:** India (Primary)
**Currency:** INR (Indian Rupees) — Annual-first billing
**GST:** 18% extra on all prices (standard B2B practice in India)
**Evidence Sources:**
- Codebase feature flag audit (~66 flags, 49 in TIER_GATES, 15+ modules)
- AlmaShines public pricing (Indian competitor, 100-300 USD/mo institutional)
- Indian School ERP market research (INR 20K-4L/year institutional)
- LoEstro Research: Campus SaaS India 4-15 USD/student/year ceiling
- upGrowth India SaaS Pricing Study (price sensitivity 60-70% below Western markets)

---

## 0. PROPOSED BETTER STRUCTURE (vs Your 5-Point Request)

Your original ask was:
1. Modules, features, subs
2. Add-ons
3. 3 tiers
4. Pricing
5. Onboarding + integrations

**@PricingArchitect + @ProductManager consensus:** The above is a feature list, not a pricing strategy.
Here is the improved structure we recommend for a living pricing document:

| Section | Why Added | Persona Owner |
|---------|-----------|---------------|
| **0. Market Context & Evidence** | Indian pricing without market evidence is guesswork | @ClaimSafety |
| **1. Complete Module-Feature Tree** | Your original #1, but with tier assignment per feature | @ProductManager |
| **2. Add-On Catalog** | Your original #2, with activation logic | @PricingArchitect |
| **3. Tier Architecture & Positioning** | Your original #3, with persona-driven naming | @SalesGTM |
| **4. India-Specific Pricing** | Your original #4, with annual-first psychology | @PricingArchitect |
| **5. Onboarding & Implementation Tiers** | Your original #5, with time-to-value mapping | @ProductManager |
| **6. Integration Ecosystem** | Your original #5 expanded, with API tier gating | @SaaSArchitect |
| **7. Go-to-Market Playbook for India** | **NEW** — discount rules, land-and-expand, sales cycle | @SalesGTM |
| **8. Risk & Claim Safety** | **NEW** — what is proven vs aspirational | @ClaimSafety |

**Why this is better:** Separates *what you sell* (features) from *how you sell it* (GTM) from *what you can claim* (evidence).
Prevents the common founder mistake of building a pricing page before building a pricing strategy.

---

## 1. MARKET CONTEXT & EVIDENCE (India)

### 1.1 The Indian Institution Budget Reality

| Segment | Annual IT/SaaS Budget | Alumni SaaS Tolerance | Evidence |
|---------|----------------------|----------------------|----------|
| Small Colleges (affiliated, <1,000 students) | INR 50K-2L total | INR 15K-50K/year | 73% allocate <1% to admin tech |
| Mid Private Colleges (autonomous, 1K-3K students) | INR 2L-8L total | INR 50K-2L/year | Source: Edutinker, Chanakya ERP pricing |
| Deemed Universities / Multi-campus (3K-10K students) | INR 5L-25L total | INR 1.5L-8L/year | Source: AlmaShines Pro/Advanced tier uptake |
| Large University Groups (10K+ students, 5+ institutes) | INR 25L+ total | INR 5L-20L/year + AMC | Source: AlmaShines Enterprise 8,000 USD one-time |

**Key Insight (@PricingArchitect):** Indian institutions prefer **annual flat-rate** over per-user or per-month.
Monthly recurring is alien to Indian education procurement. They want: "INR X per year, inclusive of everything, with GST invoice."

### 1.2 Competitive Anchors (Annualized to INR)

| Competitor | Their Price (USD) | Converted to INR/Year | Their Limit |
|------------|------------------|----------------------|-------------|
| AlmaShines Booster | 100/mo | ~INR 10,00,000/year | 3,000 members |
| AlmaShines Pro | 200/mo | ~INR 20,00,000/year | Unlimited |
| AlmaShines Advanced | 300/mo | ~INR 30,00,000/year | Unlimited + digital cards |
| Hivebrite | Not public | ~15K-50K USD/year globally | Community platform |
| Indian School ERP (Edutinker) | — | INR 20K-4L/year | Per-student model |

**Strategic Gap:** AlmaShines is priced in USD for global export, leaving a massive whitespace for an **India-priced, INR-billed** competitor at 1/3rd to 1/5th the cost.

### 1.3 Pricing Psychology for India

- **Round to 9s:** INR 49,999 feels cheaper than INR 50,000. But for institutions, **round lakhs** (INR 1,00,000, INR 2,00,000) convey seriousness.
- **Annual-first, monthly as option:** Offer 2 months free on annual ("Pay for 10, get 12").
- **GST separate:** Always show "+18% GST" — hiding it destroys trust in India.
- **No per-user math:** Institutions hate counting users. Use alumni-band tiers.
- **AMC vs SaaS:** Indian buyers understand "Annual Maintenance Contract." Frame SaaS as "Annual Subscription with free updates."

---

## 2. COMPLETE MODULE -> FEATURE -> SUB-FEATURE HIERARCHY

> **Source:** Codebase audit of frontend/src/components/, frontend/src/pages/, supabase/migrations/, supabase/functions/, and useFeatureFlag.js TIER_GATES.
Every item below is **PROVEN** to exist in code.

---

### MODULE 1: AUTH & ONBOARDING

| Feature | Sub-Features | Flag Key | Tier Assignment |
|---------|-------------|----------|-----------------|
| **Authentication** | OAuth (Google), Email/Password, Password Reset, Session Management | *(core)* | All Tiers |
| **Registration** | Role selection (Student/Alumni/Admin/Employer), Email verification | *(core)* | All Tiers |
| **Account Status** | Pending -> Approved -> Rejected workflow | *(core)* | All Tiers |
| **Security Settings** | 2FA setup, Password change, Active sessions | *(core)* | All Tiers |
| **AI Profile Completion** | Groq-powered bio/suggestion generation | profile_genie_enabled | Transform Only |

### MODULE 2: DASHBOARD

| Feature | Sub-Features | Flag Key | Tier Assignment |
|---------|-------------|----------|-----------------|
| **Main Dashboard** | Role-specific widgets, Quick actions | news_enabled | All Tiers |
| **Health Widget** | System status, service health | *(none)* | All Tiers |
| **News Widget** | Latest announcements feed | news_enabled | All Tiers |
| **Dashboard Export** | Widget data export | *(none)* | Engage + Transform |
| **Customization** | Widget reorder, hide/show | *(none)* | Transform Only |

### MODULE 3: ALUMNI DIRECTORY

| Feature | Sub-Features | Flag Key | Tier Assignment |
|---------|-------------|----------|-----------------|
| **Browse Directory** | Public profiles, basic search, pagination | directory_enabled | All Tiers |
| **Advanced Filters** | Multi-criteria search, batch filter, company filter | directory_advanced_filters_enabled | Engage + Transform |
| **Profile Analytics** | Views count, search appearances | directory_profile_analytics_enabled | Transform Only |
| **Company Profiles** | /companies/:id view, company alumni list | *(none)* | All Tiers |
| **Edit Company** | Company claim, logo, description | manage:company_profile | All Tiers (permission) |
| **AI Career Fit** | Job-candidate match analysis | career_fit_enabled | Transform Only |
| **Privacy Controls** | Profile visibility (Public/Alumni-only/Private) | *(none)* | All Tiers |
| **CSV Export** | Directory export (admin) | *(admin)* | Transform Only |
| **GDPR Data Export** | Self-service profile export | data_export_enabled | Transform Only |

### MODULE 4: JOB PORTAL

| Feature | Sub-Features | Flag Key | Tier Assignment |
|---------|-------------|----------|-----------------|
| **Browse Jobs** | Job listings, filter by type/location/company | jobs_enabled | All Tiers |
| **Bookmark Jobs** | Save for later | *(none)* | All Tiers |
| **Job Alerts** | Create/edit alert criteria, email notifications | job_alerts_enabled | Engage + Transform |
| **Priority Job Alerts** | Early notification (24h before public) | priority_job_alerts_enabled | Transform Only |
| **Post Jobs (Alumni)** | Alumni-created job leads | alumni_job_leads_enabled | Engage + Transform |
| **Employer Jobs** | Enterprise/company posted jobs | employer_jobs_enabled | Employer Add-On |
| **Job Applications** | Apply with resume, cover note, status tracking | *(none)* | All Tiers |
| **Withdraw Application** | Cancel application with reason | *(none)* | All Tiers |
| **Offer Letters** | Upload, view, accept/reject offer | offer_letters_enabled | Engage + Transform |
| **Application Tracking** | Employer view of applicants, pipeline stages | *(none)* | Employer Add-On |
| **Manage Applications** | Employer actions (shortlist, reject, interview) | *(none)* | Employer Add-On |
| **AI Job Post Assistant** | AI-generated job descriptions | ai_features_enabled | Transform Only |
| **AI Fit Score** | Candidate-job match scoring | career_fit_enabled | Transform Only |
| **Resume Upload** | PDF/DOCX upload, parse | *(none)* | All Tiers |

### MODULE 5: EVENTS

| Feature | Sub-Features | Flag Key | Tier Assignment |
|---------|-------------|----------|-----------------|
| **Events Browse** | List/grid view, calendar integration, filter by type | events_enabled | All Tiers |
| **Event Detail** | Description, map, organizer, attendees list | *(none)* | All Tiers |
| **Event RSVPs** | Register/cancel, attendee count | event_rsvps_enabled | All Tiers |
| **My Registrations** | Attendee view of upcoming/past events | *(none)* | All Tiers |
| **Event Payments** | Paid tickets, UPI/Card/Razorpay integration | event_payments_enabled | Engage + Transform |
| **Waitlist** | Auto-promote when spots open | event_waitlist_enabled | Transform Only |
| **Early Access** | Pre-release to premium members | events_early_access_enabled | Transform Only |
| **Event Feedback** | Post-event surveys, ratings | event_feedback_enabled | Transform Only |
| **Create/Edit Event** | Admin event management | *(admin)* | All Tiers (admin) |
| **Event Moderation** | Admin panel: approve, feature, cancel | *(admin)* | All Tiers |
| **Mock Payments** | Test mode for events | mock_payments_enabled | All Tiers (dev) |
| **Provider Payments** | Real payment processing | payments_mock_mode_enabled | All Tiers |
| **Google Calendar Integration** | Auto-sync events to calendar | *(edge)* | Engage + Transform |
| **Event Broadcast** | Bulk email/SMS to registrants | *(edge)* | Transform Only |
| **Event Reminders** | Cron-based email/WhatsApp reminders | *(edge)* | Engage + Transform |

### MODULE 6: GROUPS / CHAPTERS

| Feature | Sub-Features | Flag Key | Tier Assignment |
|---------|-------------|----------|-----------------|
| **Groups Browse** | Discover groups, join requests | groups_enabled | All Tiers |
| **Group Posts** | Create post, rich text, image upload | group_posts_enabled | All Tiers |
| **Post Reactions** | Like, celebrate, support | *(none)* | All Tiers |
| **Comments** | Threaded comments, reply | *(none)* | All Tiers |
| **Post Reporting** | Report inappropriate content | *(none)* | All Tiers |
| **Alumni-Only Groups** | Restricted to verified alumni | alumni_only_groups_enabled | Engage + Transform |
| **Group Campaigns** | Fundraising within groups | group_campaigns_enabled | Transform + Giving Add-On |
| **Group Management** | Admin/moderator tools, membership approval | group_management_enabled | Engage + Transform |
| **Group Analytics** | Engagement metrics, growth | *(none)* | Transform Only |
| **Invite System** | Email invites to group | *(none)* | All Tiers |
| **Group Messaging** | Dedicated group chat | group_messaging_enabled | Engage + Transform |

### MODULE 7: MENTORSHIP

| Feature | Sub-Features | Flag Key | Tier Assignment |
|---------|-------------|----------|-----------------|
| **Mentorship Hub** | Central landing for mentors/mentees | mentorship_enabled | Engage + Transform |
| **Mentor Directory** | Browse approved mentors, filter by expertise | *(none)* | Engage + Transform |
| **Request Mentorship** | Send request with message | *(none)* | Engage + Transform |
| **Mentor Profile** | View mentor details, availability, expertise | *(none)* | Engage + Transform |
| **Become a Mentor** | Registration form, admin approval workflow | *(none)* | Engage + Transform |
| **Become a Mentee** | Registration, preference setting | *(none)* | Engage + Transform |
| **Session Scheduling** | Calendar booking, timezone aware, conflict detection | mentorship_scheduling | Engage + Transform |
| **Video Sessions** | Google Meet auto-generation | *(none)* | Engage + Transform |
| **Session Reschedule/Cancel** | With reason, notification | *(none)* | Engage + Transform |
| **Admin Mentor Approvals** | Review applications, approve/reject with reason | *(admin)* | All Tiers (admin) |
| **AI Mentor Match** | AI-powered mentor-mentee pairing | mentor_match_ai_enabled | Transform Only |
| **Mentorship Analytics** | Match rates, completion rates | *(none)* | Transform Only |
| **GDPR Export** | Mentorship data export | *(none)* | Transform Only |
| **Rate Limiting** | Max 3 requests/day, max 2 pending | *(RPC)* | All Tiers |
| **Audit Logging** | All mentorship actions logged | *(trigger)* | All Tiers |

### MODULE 8: MESSAGING

| Feature | Sub-Features | Flag Key | Tier Assignment |
|---------|-------------|----------|-----------------|
| **Direct Messages** | 1:1 real-time chat (Supabase realtime) | messaging_enabled | All Tiers |
| **Conversations List** | Sidebar with search, unread count | *(none)* | All Tiers |
| **Chat Window** | Message bubbles, timestamps, auto-scroll | *(none)* | All Tiers |
| **Connection Gating** | Only connected users can DM | *(none)* | All Tiers |
| **Rate Limiting** | 50 messages/minute/user | *(backend)* | All Tiers |
| **Message Retention** | Soft delete + 30-day cleanup | *(backend)* | All Tiers |
| **File Attachments** | Image/doc upload in DMs | dm_attachments_enabled | Engage + Transform |
| **Message Search** | Full-text search across DMs | message_search_enabled | Transform Only |
| **Read Receipts** | Seen/delivered status | read_receipts_enabled | Engage + Transform |
| **Group Messaging** | Chat within groups | group_messaging_enabled | Engage + Transform |
| **Message Moderation** | Report message, admin review | *(none)* | All Tiers |
| **Admin Batch Stats** | Optimized conversation metrics | *(none)* | Transform Only |
| **Pagination** | Load more messages | *(none)* | All Tiers |
| **Keyboard Navigation** | Enter to send, Escape to close | *(none)* | All Tiers |
| **Admin Resolution Notes** | Internal admin notes on reports | *(none)* | Transform Only |
| **Batch Resolve/Dismiss** | Bulk moderation actions | *(none)* | Transform Only |
| **Export Reports** | CSV download of moderation data | *(none)* | Transform Only |
| **Super Admin Hard Delete** | Permanent message removal | *(none)* | Transform Only |
| **GDPR Data Export** | Self-service DM history export | data_export_enabled | Transform Only |

### MODULE 9: NEWS / ANNOUNCEMENTS

| Feature | Sub-Features | Flag Key | Tier Assignment |
|---------|-------------|----------|-----------------|
| **News Feed** | Browse articles, categories, pinned | news_enabled | All Tiers |
| **Article Detail** | Full read, author, date, related | *(none)* | All Tiers |
| **Article Comments** | Threaded comments on news | *(none)* | All Tiers |
| **Admin News Manager** | Create, edit, delete, draft | *(admin)* | All Tiers |
| **Scheduled Publishing** | Auto-publish at future date/time | *(none)* | Engage + Transform |
| **Bulk Operations** | Bulk archive, bulk publish | *(none)* | Transform Only |
| **News Analytics Export** | JSON/CSV export of engagement | *(none)* | Transform Only |
| **Push Notifications** | Breaking news alerts | news_push_notifications_enabled | Transform Only |
| **News Images** | Featured image upload | *(none)* | All Tiers |
| **Group News** | News scoped to specific groups | *(none)* | All Tiers |

### MODULE 10: ALUMNI GIVING / HUB

| Feature | Sub-Features | Flag Key | Tier Assignment |
|---------|-------------|----------|-----------------|
| **Browse Giving Items** | Active campaigns, causes, items | alumni_giving_enabled | Transform + Giving Add-On |
| **Item Detail** | View cause, contribute, share | alumni_giving_enabled | Transform + Giving Add-On |
| **My Contributions** | Track personal giving history | alumni_giving_enabled | Transform + Giving Add-On |
| **Campaigns (Group)** | Group-level fundraising | group_campaigns_enabled | Transform + Giving Add-On |
| **Mock Contributions** | Test mode for staging | alumni_giving_mock_mode_enabled | All Tiers (dev) |
| **Recurring Contributions** | Monthly/annual scheduled giving | alumni_giving_recurring_enabled | Transform + Giving Add-On |
| **White-Label Giving** | Custom branding on giving pages | alumni_giving_white_label_enabled | Transform + Giving Add-On |
| **Public Leaderboard** | Anonymized giving leaderboard | alumni_giving_leaderboard_enabled | All Tiers (public) |
| **Admin Queue** | Verify, reject, cancel contributions | *(admin)* | Transform + Giving Add-On |
| **Admin Analytics** | Giving reports, trends, CSV export | alumni_giving_analytics_export_enabled | Transform + Giving Add-On |
| **Audit SIEM Export** | JSON audit log export | alumni_giving_audit_siem_export_enabled | Transform + Giving Add-On |
| **Receipt PDF** | Auto-generated 80G tax receipt | *(none)* | Transform + Giving Add-On |
| **Payment Gateway** | Razorpay/UPI/Card integration | *(backend)* | Transform + Giving Add-On |

### MODULE 11: ADMIN CONSOLE

| Feature | Sub-Features | Flag Key | Tier Assignment |
|---------|-------------|----------|-----------------|
| **User Management** | View, edit roles, approve/reject, bulk invite | *(admin)* | All Tiers |
| **Permissions Management** | Role-permission matrix | *(admin)* | All Tiers |
| **Admin Dashboard** | Metrics, health, quick actions | *(admin)* | All Tiers |
| **App Settings** | Platform config, feature toggles | *(admin)* | All Tiers |
| **Health Dashboard** | Service status, cron monitoring | *(admin)* | Transform Only |
| **Security Check** | Audit logs, RLS status, anomaly alerts | *(admin)* | Transform Only |
| **Admin Invite User** | Bulk email invites with role | *(edge)* | All Tiers |
| **Admin Narrative** | AI-generated admin summaries | *(edge)* | Transform Only |

### MODULE 12: AI FEATURES

| Feature | Sub-Features | Flag Key | Tier Assignment |
|---------|-------------|----------|-----------------|
| **AI Profile Completion** | Groq-powered profile suggestions | profile_genie_enabled | Transform Only |
| **AI Job Post Assistant** | Generate job descriptions | ai_features_enabled | Transform Only |
| **AI Career Fit** | Match candidate to job | career_fit_enabled | Transform Only |
| **AI Mentor Match** | Pair mentors and mentees | mentor_match_ai_enabled | Transform Only |
| **AI Job Alert Suggestions** | Smart alert criteria | ai_features_enabled | Transform Only |
| **Smart Digest** | AI-curated weekly email | *(none)* | Transform Only |
| **Tone Rewrite** | Message tone adjustment | *(edge)* | Transform Only |
| **Alert Suggestions** | Generate engagement alerts | *(edge)* | Transform Only |

### MODULE 13: HELP & FEEDBACK / SUPPORT QUEUE

| Feature | Sub-Features | Flag Key | Tier Assignment |
|---------|-------------|----------|-----------------|
| **Support Widget** | Floating help widget | *(none)* | All Tiers |
| **Ticket Creation** | Create support ticket, category, priority | *(none)* | All Tiers |
| **My Tickets** | View ticket history, status | *(none)* | All Tiers |
| **Ticket Detail** | Reply with attachments, view thread | *(none)* | All Tiers |
| **Help Article Search** | Search knowledge base | *(none)* | All Tiers |
| **Admin Support Queue** | Filter, assign, paginate, keyboard nav | *(admin)* | All Tiers |
| **Admin Ticket Detail** | Status change, assign, reply, internal notes | *(admin)* | All Tiers |
| **Browser Diagnostics** | Auto-capture browser info | *(none)* | All Tiers |

### MODULE 14: PROFILE & SETTINGS

| Feature | Sub-Features | Flag Key | Tier Assignment |
|---------|-------------|----------|-----------------|
| **Profile Edit** | Personal info, bio, headline, social links | *(none)* | All Tiers |
| **Public Profile Preview** | View profile as others see it | viewProfileAsPreview | All Tiers |
| **Avatar Upload/Delete** | Profile photo crop/upload | *(none)* | All Tiers |
| **Security Settings** | Password, 2FA, active sessions | *(none)* | All Tiers |
| **Change Email** | Email update with verification | *(none)* | All Tiers |
| **Professional Achievements** | Awards, certifications, milestones | *(none)* | All Tiers |
| **Additional Degrees** | Multiple education records | *(none)* | All Tiers |
| **Notification Preferences** | Email, push, SMS opt-ins | *(none)* | All Tiers |
| **Privacy Settings** | Profile visibility, contact sharing | *(none)* | All Tiers |
| **GDPR Data Export** | Full data download request | data_export_enabled | Transform Only |
| **Account Deletion** | Self-service delete with grace period | *(none)* | All Tiers |

### MODULE 15: NOTIFICATIONS

| Feature | Sub-Features | Flag Key | Tier Assignment |
|---------|-------------|----------|-----------------|
| **In-App Notifications** | Real-time bell, dropdown, mark read | *(none)* | All Tiers |
| **Email Notifications** | Digest, instant, transactional | *(none)* | All Tiers |
| **Push Notifications** | Browser push | *(none)* | Transform Only |
| **Telegram Notifications** | Bot-based alerts | *(edge)* | Transform Only |
| **Weekly Digest** | Curated email digest | *(edge)* | Engage + Transform |
| **Notification Preferences** | Granular opt-in/opt-out | *(none)* | All Tiers |

### MODULE 16: ACADEMICS (Student Portal)

| Feature | Sub-Features | Flag Key | Tier Assignment |
|---------|-------------|----------|-----------------|
| **Academic Profile** | Batch, course, graduation year, roll number | *(none)* | All Tiers |
| **Graduation Transition** | Student -> Alumni auto-transition | *(edge)* | All Tiers |
| **Class Groups** | Auto-created batch groups | *(none)* | All Tiers |
| **Transcript/Result View** | Academic performance (if integrated) | *(none)* | Engage + Transform |

### MODULE 17: LANDING PAGE & MARKETING

| Feature | Sub-Features | Flag Key | Tier Assignment |
|---------|-------------|----------|-----------------|
| **Public Landing Page** | Hero, Features, Testimonials, CTA, FAQ, Footer | *(none)* | All Tiers (public) |
| **SEO Optimization** | Meta tags, structured data | *(none)* | All Tiers |
| **Technology Section** | Stack showcase | *(none)* | All Tiers |
| **Trusted By Logos** | Social proof | *(none)* | All Tiers |

### MODULE 18: COMPLIANCE & DATA MANAGEMENT

| Feature | Sub-Features | Flag Key | Tier Assignment |
|---------|-------------|----------|-----------------|
| **GDPR Data Export** | Self-service data download | data_export_enabled | Transform Only |
| **GDPR Data Deletion** | Account erasure request | *(none)* | All Tiers |
| **Activity Logging** | Audit trail for admin actions | *(none)* | All Tiers |
| **User Consent Tracking** | Opt-in audit | *(none)* | All Tiers |
| **Privacy Policy / ToS** | Legal pages | *(none)* | All Tiers |
| **IP Rate Limiting** | Abuse prevention | *(none)* | All Tiers |
| **Registration Throttling** | Spam prevention | *(none)* | All Tiers |

### MODULE 19: MULTITENANCY & ENTERPRISE INFRASTRUCTURE

| Feature | Sub-Features | Flag Key | Tier Assignment |
|---------|-------------|----------|-----------------|
| **Tenant Isolation** | Database-level tenant separation | *(none)* | Transform Only |
| **Tenant Feature Flags** | Per-tenant feature toggles | *(none)* | Transform Only |
| **Tenant Membership** | Multi-institute user mapping | *(none)* | Transform Only |

### MODULE 20: MONITORING & HEALTH

| Feature | Sub-Features | Flag Key | Tier Assignment |
|---------|-------------|----------|-----------------|
| **System Health Dashboard** | Service status, cron monitoring | *(none)* | Transform Only |
| **API Health Checks** | Endpoint monitoring | *(none)* | Transform Only |
| **Database Health** | Query performance | *(none)* | Transform Only |
| **Execution Logs** | Cron run history | *(none)* | Transform Only |

---

## 3. ADD-ON CATALOG

> **@PricingArchitect Rule:** Add-ons must be **independently valuable** and **non-core**.
If an institution needs it to get basic value, it is a tier feature, not an add-on.

| # | Add-On | What is Included | Standalone Price (Annual) | Bundled In |
|---|--------|------------------|--------------------------|------------|
| 1 | **AI Power Pack** | AI Profile Genie, AI Job Post Assistant, AI Career Fit, AI Mentor Match, Smart Digest, Tone Rewrite | INR 25,000/year | Transform Tier |
| 2 | **Giving and Fundraising Pack** | Alumni Giving Hub, Recurring Contributions, Campaigns, White-Label Giving, Receipt PDFs, Razorpay Integration, Public Leaderboard, Admin Analytics | INR 35,000/year | Transform Tier |
| 3 | **Employer Connect Pack** | Employer job posting, Application Tracking, Manage Applications, Priority job alerts for employer posts, Employer dashboard, Resume database access | INR 25,000/year/employer | Transform Tier (institution-sponsored) or Employer direct |
| 4 | **Advanced Analytics Pack** | Dashboard export, Directory analytics, News analytics, Giving analytics, Mentorship analytics, Custom report builder, Scheduled reports | INR 20,000/year | Transform Tier |
| 5 | **White-Label Mobile App** | Branded Android + iOS app (React Native), App Store publishing support, Push notifications | INR 50,000/year | Transform Tier |
| 6 | **SSO and Identity Pack** | SAML 2.0, OAuth 2.0, Google Workspace SSO, Microsoft Entra ID (Azure AD), Auto-provisioning | INR 30,000/year | Transform Tier |
| 7 | **API Access Pack** | REST API keys, Webhook management, Rate limit: 10K req/day, Sandbox environment, Developer docs | INR 20,000/year | Transform Tier |
| 8 | **Communication Booster** | 100,000 email credits/mo (beyond included), WhatsApp Business API integration, SMS gateway (Twilio/MSG91), Telegram broadcast | INR 15,000/year | Transform Tier |
| 9 | **Data Migration and Onboarding** | Bulk CSV/Excel import, legacy data migration, custom field mapping, dedicated onboarding specialist, 4-week implementation | INR 35,000 one-time | Available to all tiers |
| 10 | **Professional Services** | Glassdoor/AmbitionBox optimization, Employee surveys, Talent testimonials, Employee recognition, Rating management | INR 20,000/year | Transform Tier |
| 11 | **Election and Voting** | Digital elections, secure voting, candidate management, results dashboard | INR 15,000/year | Transform Tier |
| 12 | **Digital Alumni ID Card** | QR-enabled ID cards, campus/event access verification, secure scannable cards | INR 10,000/year | Engage + Transform |

---

## 4. TIER ARCHITECTURE and POSITIONING

### 4.1 Tier Naming Rationale (@SalesGTM + @ProductManager)

| Name Option | Psychology | Verdict |
|-------------|-----------|---------|
| Starter / Plus / Enterprise | Generic SaaS, no emotion | Weak for India |
| Basic / Professional / Ultimate | Overused, cheapens product | Weak |
| **Connect / Engage / Transform** | Action-oriented, outcome-based | **Recommended** |
| Campus Lite / Campus Pro / University Transform | Education-specific, clear value ladder | **Alternative** |

**Selected for this document:**
- **Connect** (Free) — "Connect with your alumni network"
- **Engage** (Paid) — "Engage your community meaningfully"
- **Transform** (Premium) — "Transform your institution's alumni relations"

---

### 4.2 Tier Definitions

#### TIER 1: CONNECT (Free Forever)

**Target:** Small colleges (<500 students), pilot programs, affiliated colleges with zero alumni budget
**Positioning:** "Get your alumni online in 10 minutes. Zero cost."
**Limits:** 500 registered alumni, basic functionality only

| Category | Included |
|----------|----------|
| **Directory** | Basic search, public profiles, connection requests |
| **Events** | Browse + RSVP (2 events/month max), no payments |
| **Groups** | Join public groups, read posts, comment |
| **News** | Read articles, comment |
| **Jobs** | Browse jobs, apply, bookmark |
| **Messaging** | 1:1 DM with connections |
| **Support** | Community support only (no tickets) |
| **Admin** | Basic user approval, 1 admin seat |
| **Branding** | ForgeCircle branding, no white-label |

**Hard Limits:**
- 500 registered users max
- 2 events created per month
- No payment processing
- No mentorship
- No AI features
- No analytics export
- Email support only (48h response)

---

#### TIER 2: ENGAGE (Paid — Core Revenue Driver)

**Target:** Private colleges, autonomous institutions, deemed universities (500-3,000 alumni)
**Positioning:** "The complete alumni engagement suite."
**Price:** INR 49,999/year + 18% GST

| Category | Included |
|----------|----------|
| **Directory** | Advanced filters, profile analytics, privacy controls |
| **Events** | Unlimited events, RSVPs, paid tickets, Google Calendar sync, reminders |
| **Groups** | Alumni-only groups, group management, group messaging, post reactions |
| **News** | Scheduled publishing, push notifications |
| **Jobs** | Job alerts, priority alerts, alumni job posting, offer letters |
| **Messaging** | File attachments, read receipts, group messaging |
| **Mentorship** | Full module: mentor directory, requests, scheduling, video sessions |
| **Support** | Ticket system, knowledge base, email support (24h response) |
| **Admin** | Full admin console, 3 admin seats, CSV import/export |
| **Notifications** | Weekly digest, email + in-app |
| **Academics** | Graduation transition, class groups |
| **Branding** | Custom colors + logo on web |

**Included Quotas:**
- Up to 3,000 registered alumni
- Unlimited events
- 50,000 email credits/month
- 3 admin seats
- Standard support (24h SLA)

---

#### TIER 3: TRANSFORM (Premium — LTV Maximizer)

**Target:** Universities, multi-campus groups, large deemed universities (3,000+ alumni), institutions wanting white-label
**Positioning:** "The institutional-grade platform with AI, SSO, and white-label."
**Price:** INR 1,99,999/year + 18% GST

| Category | Everything in Engage PLUS |
|----------|--------------------------|
| **AI** | Profile Genie, Job Post Assistant, Career Fit, Mentor Match, Smart Digest, Tone Rewrite |
| **Giving** | Full giving hub + fundraising (requires Giving Add-On activation if not bundled) |
| **Analytics** | Advanced analytics, custom report builder, scheduled exports, dashboard customization |
| **Messaging** | Message search, admin batch stats, resolution notes, super admin hard delete |
| **Events** | Waitlist, early access, event feedback surveys, event broadcast |
| **Directory** | AI Career Fit, CSV export, GDPR export |
| **Jobs** | AI Fit Score, AI Job Post Assistant, employer job portal |
| **Admin** | Unlimited admin seats, health dashboard, security check, admin narrative AI |
| **Branding** | Full white-label (custom domain, colors, logo), white-label mobile app ready |
| **Infrastructure** | SSO (SAML/OAuth), API access, tenant isolation, webhook management |
| **Support** | Dedicated Customer Success Manager, 4h SLA, phone support |
| **Quotas** | Unlimited alumni, 500,000 email credits/month, unlimited admins |

---

## 5. INDIA-SPECIFIC PRICING TABLES

### 5.1 Institution Pricing (Annual, INR + GST)

| Tier | Annual Price (INR) | +18% GST | Total Payable | Alumni Limit | Best For |
|------|-------------------|----------|---------------|--------------|----------|
| **Connect** | Free | Free | Free | Up to 500 | Pilot, affiliated colleges |
| **Engage** | 49,999 | 9,000 | **58,999** | Up to 3,000 | Private colleges, autonomous |
| **Transform** | 1,99,999 | 36,000 | **2,35,999** | Unlimited | Universities, multi-campus |

**@PricingArchitect Note:** The Engage tier at ~INR 59K all-in is less than one month's salary of a mid-level administrator. This is the "impulse buy" zone for a college principal.
The Transform tier at ~INR 2.36L all-in is comparable to one senior faculty member's annual salary — serious money, but justified by institutional ROI.

---

### 5.2 Add-On Pricing (Annual, INR + GST)

| Add-On | Price | +18% GST | Who Buys |
|--------|-------|----------|----------|
| AI Power Pack | 25,000 | 4,500 | Transform tier upsell |
| Giving and Fundraising Pack | 35,000 | 6,300 | Institutions with advancement offices |
| Employer Connect Pack | 25,000/employer | 4,500/employer | Corporates or TPO offices |
| Advanced Analytics Pack | 20,000 | 3,600 | Institutions with data teams |
| White-Label Mobile App | 50,000 | 9,000 | Brand-conscious institutions |
| SSO and Identity Pack | 30,000 | 5,400 | Institutions with existing IT infra |
| API Access Pack | 20,000 | 3,600 | Institutions with dev teams or vendors |
| Communication Booster | 15,000 | 2,700 | High-engagement institutions |
| Data Migration and Onboarding | 35,000 (one-time) | 6,300 | All tiers (first year only) |
| Professional Services | 20,000 | 3,600 | Corporates using alumni for branding |
| Election and Voting | 15,000 | 2,700 | Institutions with alumni elections |
| Digital Alumni ID Card | 10,000 | 1,800 | Engage + Transform upsell |

---

### 5.3 Bundle Pricing (Transform + Common Add-Ons)

| Bundle Name | What's Included | Bundle Price | vs A La Carte | Savings |
|-------------|----------------|--------------|---------------|---------|
| **Transform Complete** | Transform + AI + Giving + Analytics + SSO + API + Communication | INR 2,99,999/year | INR 4,30,999 | **30%** |
| **Transform Growth** | Transform + AI + Analytics + Communication | INR 2,49,999/year | INR 2,79,999 | **11%** |
| **Transform Foundation** | Transform + SSO + API | INR 2,29,999/year | INR 2,49,999 | **8%** |

**@SalesGTM Rule:** Always lead with the bundle. Indian buyers love "package deals" because it removes negotiation friction.

---

### 5.4 Employer Pricing (Separate B2B2B Line)

| Plan | Annual Price | Included |
|------|-------------|----------|
| **Employer Lite** | Free | Post 1 job/month, basic applicant view |
| **Employer Pro** | INR 24,999/year | Unlimited posts, ATS features, resume database, priority alerts |
| **Employer Enterprise** | INR 74,999/year | White-label career portal, API access, dedicated recruiter seat, analytics |

**Note:** Employer Pro can be institution-sponsored (college pays to give employers access) or employer-direct.

---

## 6. ONBOARDING & IMPLEMENTATION TIERS

> **@ProductManager Rule:** Time-to-first-value must be under 30 minutes for Connect, under 4 hours for Engage, under 2 weeks for Transform.

### 6.1 Self-Service Onboarding (Connect)

| Step | Time | Action |
|------|------|--------|
| Sign up | 2 min | Email + institution name |
| Verify domain | 5 min | DNS TXT record or email verification |
| Configure basic branding | 10 min | Upload logo, select colors |
| Import first batch | 15 min | CSV upload of 50-100 alumni |
| **First alumni login** | **30 min total** | Institution is live |

**Cost:** Free (self-service only)

---

### 6.2 Guided Onboarding (Engage)

| Phase | Duration | Deliverable |
|-------|----------|-------------|
| Kickoff Call | 1 hour | Success plan, admin training |
| Data Migration | 3-5 days | CSV/Excel cleanup + import |
| Branding Setup | 1 day | Custom colors, logo, domain config |
| Admin Training | 2 hours | User management, content creation |
| Launch Campaign | 1 week | Email invite sequence to alumni |
| **Go-Live** | **2 weeks total** | Institution is fully live |

**Cost:** Included in Engage tier (no extra charge)

---

### 6.3 White-Glove Onboarding (Transform)

| Phase | Duration | Deliverable |
|-------|----------|-------------|
| Discovery Workshop | 2 hours | Stakeholder interviews, KPI definition |
| Technical Architecture | 3-5 days | SSO setup, domain mapping, API planning |
| Data Migration | 1-2 weeks | Legacy system export, custom field mapping, validation |
| Branding & White-Label | 3-5 days | Full visual identity, custom domain, mobile app config |
| Admin & CSM Training | 4 hours | Deep-dive on all admin features |
| AI Feature Calibration | 2-3 days | Prompt tuning, mentor matching baseline |
| Launch Campaign | 2 weeks | Multi-channel alumni outreach |
| **Go-Live** | **4-6 weeks total** | Institution is fully live |

**Cost:** Included in Transform tier. Optional onsite visit: INR 25,000 + travel (India metro cities)

---

## 7. INTEGRATION ECOSYSTEM

### 7.1 Native Integrations (Ready to Use)

| Integration | Type | Tier | Use Case |
|-------------|------|------|----------|
| **Google Calendar** | Calendar | Engage+ | Auto-sync events, mentorship sessions |
| **Google Meet** | Video | Engage+ | Auto-generate meeting links |
| **Razorpay** | Payments | Engage+ | INR payments, UPI, cards |
| **Stripe** | Payments | Engage+ | International card payments |
| **SendGrid / SMTP** | Email | All | Transactional + marketing emails |
| **MSG91** | SMS | Transform | Indian SMS gateway |
| **WhatsApp Business API** | Messaging | Transform + Comm Booster | Event reminders, job alerts |
| **Telegram Bot** | Notifications | Transform | Admin alerts, broadcast |
| **Supabase Auth** | Identity | All | OAuth providers |
| **Google Analytics** | Analytics | All | Website traffic tracking |
| **Sentry** | Monitoring | All | Error tracking |
| **Vercel** | Hosting | All | Edge deployment |

### 7.2 Embedded / API Integrations (Transform + API Pack)

| Integration | Type | Effort | Use Case |
|-------------|------|--------|----------|
| **SAML 2.0 (Any IdP)** | Identity | Low | Shibboleth, ADFS, custom IdP |
| **Google Workspace SSO** | Identity | Low | Gmail-based institutional login |
| **Microsoft Entra ID (Azure AD)** | Identity | Low | Office 365 institutions |
| **Zoho CRM** | CRM | Medium | Alumni relationship management sync |
| **Salesforce** | CRM | Medium | Enterprise advancement office sync |
| **HubSpot** | Marketing | Medium | Marketing automation sync |
| **Slack** | Collaboration | Low | Admin alerts, group notifications |
| **Microsoft Teams** | Collaboration | Low | Same as Slack for Microsoft shops |
| **Mailchimp** | Marketing | Low | Email campaign integration |
| **Tally / Busy** | Accounting | Medium | Indian accounting software sync |
| **SAP / Oracle ERP** | ERP | High | University ERP data sync |
| **Moodle / Canvas LMS** | LMS | Medium | Student -> Alumni transition |
| **Ellucian Banner** | SIS | High | Student information system sync |
| **iPaas (Zapier / Make)** | Workflow | Low | Citizen integrations |

### 7.3 Proposed Future Integrations (Roadmap)

| Integration | Why | Priority |
|-------------|-----|----------|
| **LinkedIn API** | Auto-import career updates, job posting | P1 |
| **Instagram Basic Display** | Social feed for alumni stories | P2 |
| **YouTube Data API** | Embed institutional video content | P2 |
| **Zoom / Jitsi** | Alternative to Google Meet for video | P2 |
| **Freshdesk / Zendesk** | External support ticket sync | P3 |
| **CleverTap / MoEngage** | Indian marketing automation | P1 |
| **WebEngage** | Indian user engagement platform | P2 |
| **Dell Boomi / MuleSoft** | Enterprise iPaaS connector | P3 |
| **Government DigiLocker** | Indian document verification | P2 |
| **UPI Deep Link (NPCI)** | Direct UPI payment links | P1 |

---

## 8. GO-TO-MARKET PLAYBOOK FOR INDIA

### 8.1 Sales Motion by Segment (@SalesGTM)

| Segment | Sales Motion | Cycle | Decision Maker | Pricing Anchor |
|---------|-------------|-------|----------------|----------------|
| Small Colleges (<1K) | Self-service + inside sales | 1-2 weeks | Registrar / IT Head | Connect (free) -> Engage upsell |
| Mid Colleges (1K-3K) | Inside sales + demo | 2-6 weeks | Principal / Director | Engage (59K all-in) |
| Deemed Universities (3K-10K) | Field sales + pilot | 1-3 months | VC / Pro-VC / Registrar | Transform (2.36L all-in) |
| University Groups (10K+) | Enterprise sales + RFP | 3-9 months | Board / Syndicate | Transform + custom AMC |
| Corporates | Direct B2B | 2-4 weeks | HR / Talent Acquisition | Employer Pro (25K) |

### 8.2 Discount Rules (@PricingArchitect + @FounderCEO)

**Hard Rules (Non-Negotiable):**
- Never discount Connect below free (it is the acquisition engine)
- Never discount Engage below INR 39,999 (floor price = 80% of list)
- Never discount Transform below INR 1,49,999 (floor price = 75% of list)
- Never give more than 20% discount without @FounderCEO approval

**Approved Discount Levers:**
| Lever | Condition | Discount | Frequency |
|-------|-----------|----------|-----------|
| **Annual prepay** | Pay full year upfront | 0% (already annual-first) | Standard |
| **Multi-year lock** | 3-year contract | 15% | Per deal |
| **Multi-campus** | 3+ campuses | 10% + free mobile app | Per deal |
| **Referral** | Referred by existing customer | 10% first year | Unlimited |
| **Early adopter** | First 10 customers in a state | 20% | Limited |
| **Non-profit / Govt** | Govt-aided college or NGO | 15% | Per deal |
| **Bundle purchase** | Transform + 3+ add-ons | 20% (built into bundle) | Standard |

### 8.3 Land-and-Expand Playbook

**Land:**
1. Offer Connect free to IT heads at education conferences (EdTech India, FICCI Higher Education)
2. Run "Alumni Week" pilot: Free Engage for 30 days, no credit card
3. Give free Employer Pro to 3 companies in the college's placement cell

**Expand:**
1. **Month 3:** Alumni count hits 500 -> upsell Engage ("You are at the Connect limit")
2. **Month 6:** Event payment success -> upsell Giving Pack ("You collected INR 2L through events; ready for donations?")
3. **Month 9:** Mentorship active -> upsell AI Pack ("200 mentorship requests; AI matching would reduce admin time by 80%")
4. **Year 2:** Renew at Transform with SSO + White-label ("Your alumni deserve a branded experience")

### 8.4 Channel Strategy

| Channel | Role | Commission | Target |
|---------|------|------------|--------|
| **Direct (Website)** | Self-serve Connect signups | N/A | 30% of Connect leads |
| **Inside Sales** | Engage conversions | Base + 5% of ARR | 60% of Engage revenue |
| **Field Sales** | Transform conversions | Base + 7% of ARR | 80% of Transform revenue |
| **Resellers** | Regional partners (Chennai, Pune, Bangalore) | 15-20% of first year | 20% of total |
| **Referrals** | Existing customer referrals | 10% credit or cash | 10% of new deals |

### 8.5 Pricing Page Copy (Recommended)

**Headline:** "Pricing that respects Indian education budgets."
**Subhead:** "Annual plans. No per-user fees. GST invoice included."

**Trust Signals to Add:**
- "Trusted by 50+ Indian institutions" (when true)
- "Razorpay + UPI accepted" (critical for India)
- "GST-compliant invoices (18%)"
- "Data stays in India (Supabase Mumbai region)" (if true)
- "ISO 27001 certified" (when achieved)

---

## 9. RISK & CLAIM SAFETY

### 9.1 Evidence Classification

| Claim | Status | Evidence | Allowed? |
|-------|--------|----------|----------|
| 66 feature flags exist | **PROVEN** | useFeatureFlag.js + migrations | Yes |
| 49 flags in TIER_GATES | **PROVEN** | useFeatureFlag.js lines 11-82 | Yes |
| 20 modules exist in code | **PROVEN** | Directory scan + component inventory | Yes |
| AI features use Groq | **PROVEN** | groqProxy.ts, ai-job-post-assistant | Yes |
| Subscription billing works | **NOT PROVEN** | No payment gateway integration for plans found | **No** |
| profiles.plan column exists | **PROVEN** | Schema migration 2026-06-15 | Yes |
| user_subscriptions table exists | **PROVEN** | Schema migration 2026-06-15 | Yes |
| get_user_plan() RPC works | **PROVEN** | useFeatureFlag.js calls it | Yes |
| Razorpay is integrated | **PARTIALLY PROVEN** | Backend functions exist, but not verified end-to-end | **Caution** |
| White-label mobile app ready | **NOT PROVEN** | React Native code exists in archive, not in active build | **No** |
| SSO works | **NOT PROVEN** | Flags exist, no verified SAML flow | **No** |

### 9.2 Pricing Claims That Are NOT Safe

**DO NOT claim until proven:**
- "Used by 50+ Indian institutions" (count actual paying customers first)
- "White-label mobile app included" (verify app store submission works)
- "SSO with any SAML provider" (test with at least 2 IdPs)
- "UPI payments accepted" (verify Razorpay UPI flow in staging)
- "INR 59K all-in" (verify your own unit economics at that price)

### 9.3 Recommended Next Steps (Before Publishing Pricing)

1. **@SaaSArchitect:** Implement actual subscription billing (Razorpay/Stripe) for plan upgrades
2. **@QAEngineer:** End-to-end test the entire upgrade flow: Connect -> Engage -> Transform
3. **@SecurityAudit:** Verify Razorpay webhook idempotency and refund flow
4. **@ProductManager:** Run 5 customer discovery interviews with Indian college principals to validate price points
5. **@PricingArchitect:** Build a unit economics model at INR 49,999 and INR 1,99,999 to verify positive gross margin
6. **@ClaimSafety:** Do not publish this pricing page until items 1-5 are complete

---

## APPENDIX A: COMPLETE FEATURE FLAG TO TIER MAPPING

| Flag Key | Connect | Engage | Transform | Add-On |
|----------|:-------:|:------:|:---------:|:------:|
| directory_enabled | ✅ | ✅ | ✅ | — |
| directory_advanced_filters_enabled | ❌ | ✅ | ✅ | — |
| directory_profile_analytics_enabled | ❌ | ❌ | ✅ | — |
| jobs_enabled | ✅ | ✅ | ✅ | — |
| job_alerts_enabled | ❌ | ✅ | ✅ | — |
| priority_job_alerts_enabled | ❌ | ❌ | ✅ | — |
| alumni_job_leads_enabled | ❌ | ✅ | ✅ | — |
| employer_jobs_enabled | ❌ | ❌ | ✅ | Employer Pack |
| offer_letters_enabled | ❌ | ✅ | ✅ | — |
| events_enabled | ✅ | ✅ | ✅ | — |
| event_rsvps_enabled | ✅ | ✅ | ✅ | — |
| event_payments_enabled | ❌ | ✅ | ✅ | — |
| event_waitlist_enabled | ❌ | ❌ | ✅ | — |
| events_early_access_enabled | ❌ | ❌ | ✅ | — |
| event_feedback_enabled | ❌ | ❌ | ✅ | — |
| groups_enabled | ✅ | ✅ | ✅ | — |
| group_posts_enabled | ✅ | ✅ | ✅ | — |
| alumni_only_groups_enabled | ❌ | ✅ | ✅ | — |
| group_management_enabled | ❌ | ✅ | ✅ | — |
| group_campaigns_enabled | ❌ | ❌ | ✅ | Giving Pack |
| group_messaging_enabled | ❌ | ✅ | ✅ | — |
| news_enabled | ✅ | ✅ | ✅ | — |
| news_push_notifications_enabled | ❌ | ❌ | ✅ | — |
| mentorship_enabled | ❌ | ✅ | ✅ | — |
| mentorship_scheduling | ❌ | ✅ | ✅ | — |
| mentor_match_ai_enabled | ❌ | ❌ | ✅ | AI Pack |
| messaging_enabled | ✅ | ✅ | ✅ | — |
| dm_attachments_enabled | ❌ | ✅ | ✅ | — |
| read_receipts_enabled | ❌ | ✅ | ✅ | — |
| message_search_enabled | ❌ | ❌ | ✅ | — |
| alumni_giving_enabled | ❌ | ❌ | ✅ | Giving Pack |
| alumni_giving_recurring_enabled | ❌ | ❌ | ✅ | Giving Pack |
| alumni_giving_white_label_enabled | ❌ | ❌ | ✅ | Giving Pack |
| alumni_giving_analytics_export_enabled | ❌ | ❌ | ✅ | Giving Pack |
| alumni_giving_leaderboard_enabled | ✅ | ✅ | ✅ | — |
| profile_genie_enabled | ❌ | ❌ | ✅ | AI Pack |
| career_fit_enabled | ❌ | ❌ | ✅ | AI Pack |
| ai_features_enabled | ❌ | ❌ | ✅ | AI Pack |
| data_export_enabled | ❌ | ❌ | ✅ | — |
| viewProfileAsPreview | ✅ | ✅ | ✅ | — |
| custom_branding_enabled | ❌ | ❌ | ✅ | — |
| sso_provider_enabled | ❌ | ❌ | ✅ | SSO Pack |
| api_access_enabled | ❌ | ❌ | ✅ | API Pack |
| white_label_enabled | ❌ | ❌ | ✅ | — |
| analytics_enabled | ❌ | ❌ | ✅ | Analytics Pack |
| bulk_operations_enabled | ❌ | ❌ | ✅ | — |

---

## APPENDIX B: COMPETITIVE POSITIONING MATRIX

| Capability | ForgeCircle (Proposed) | AlmaShines | Hivebrite | 360Alumni |
|------------|------------------------|------------|-----------|-----------|
| **India Pricing** | INR 49K-2L/year | USD 1.2K-3.6K/year | USD 15K+/year | USD 5K+/year |
| **White-Label** | Transform only | All paid tiers | Enterprise only | Enterprise only |
| **AI Features** | 8 features | None public | Limited | None |
| **UPI/Razorpay** | Yes | Yes (unsure) | No | No |
| **Mobile App** | Add-on | Yes (included) | Yes | Yes |
| **SSO/SAML** | Transform + add-on | Enterprise only | Enterprise only | Enterprise only |
| **Mentorship** | Engage+ | Yes | Yes | Limited |
| **Giving/Fundraising** | Transform + add-on | Yes | Yes | Yes |
| **Indian Support** | Email + phone (Transform) | Email | Email | Email |
| **GDPR/Compliance** | Built-in | Limited | Yes | Yes |

**Key Differentiator:** AI-native + India-priced + modular add-ons vs. AlmaShines' USD pricing and Hivebrite's global enterprise focus.

---

*Document Version: 2026-06-16*
*Next Review: After 5 customer interviews or first 3 paid conversions, whichever comes first*
*Owner: @PricingArchitect + @ProductManager*
*Status: DRAFT — Do not publish until ClaimSafety gates in Section 9.3 are cleared*
