# Commercial Asset Matrix

## Legend
- **Repo Evidence:** File or code path supporting the claim
- **Feature:** Product capability
- **Buyer Pain:** Institutional problem it addresses
- **Sales Claim:** Recommended external wording
- **Proof Source:** Where the proof lives
- **Risk Level:** Safe / Qualified / Caution / Unsafe
- **Usage Columns:** Where this claim fits in sales materials
- **Safe Wording:** Defensive phrasing
- **Stronger Wording:** Only if independently verified

---

## Matrix

| # | Repo Evidence | Feature | Buyer Pain | Sales Claim | Proof Source | Risk Level | Deck | Email | Demo | Website | Proposal | Objection | Case Study | Safe Wording | Stronger Wording (if proven) |
|---|---------------|---------|------------|-------------|--------------|------------|------|-------|------|---------|----------|-----------|------------|--------------|------------------------------|
| 1 | `README.md:26-33`, `routes_inventory.md:16-41` | Approval workflow for all registrations | Fake profiles, unauthorized access | Every profile is admin-approved before network access | Code, UI, DB, E2E tests | Safe | Slide 6 | Cold email 1 | Admin queue | Hero section | Implementation plan | "Who approves?" | N/A | "Admin approval required for every new user" | "Zero fake profiles enter the network" |
| 2 | `routes_inventory.md:44-49`, `STAGE1_FEATURE_INVENTORY.md:122-139` | Searchable alumni directory with filters | Scattered alumni data, no unified database | Searchable directory by batch, department, company, city | Code, UI, DB, tests | Safe | Slide 7 | Cold email 2 | Search demo | Features grid | Scope of work | "We have LinkedIn" | N/A | "Students can search alumni by industry and graduation year" | "Find a mentor in 30 seconds" |
| 3 | `routes_inventory.md:51-74`, `README.md:34-40` | Job posting, application, tracking | Jobs from alumni never reach students; manual tracking | Structured job pipeline from post to placement | Code, UI, DB, tests | Qualified | Slide 8 | Cold email 3 | Employer flow | Features grid | Scope of work | "We have a placement portal" | N/A | "Employers post jobs with admin approval; students apply in-app" | "End-to-end placement tracking" (offer letter candidate UI incomplete) |
| 4 | `routes_inventory.md:101-117`, `README.md:42-47` | Mentorship request, matching, chat | Ad-hoc mentorship; no tracking | Structured mentorship program with request/accept workflow | Code, UI, DB, tests | Qualified | Slide 9 | Cold email 4 | Request flow | Features grid | Scope of work | "Alumni don't engage" | N/A | "Students request mentors; mentors accept on their own terms" | "Integrated video scheduling" (needs Google Calendar config) |
| 5 | `routes_inventory.md:75-89`, `README.md:48-53` | Events with RSVP, capacity, feedback | WhatsApp chaos; no attendance tracking | Event management with capacity limits and real-time tracking | Code, UI, DB, tests | Qualified | Slide 10 | Cold email 5 | Event creation | Features grid | Scope of work | "We use Google Forms" | N/A | "One-click RSVP with capacity enforcement" | "Automated email reminders" (needs provider config) |
| 6 | `routes_inventory.md:90-99`, `README.md:54-59` | Groups (public/private), posts, documents | Lost WhatsApp history; no moderation | Persistent batch/department groups with documents and moderation | Code, UI, DB, tests | Safe | Slide 11 | Cold email 6 | Group demo | Features grid | Scope of work | "We have WhatsApp groups" | N/A | "Groups with full history, pinned documents, and admin moderation" | "Advanced AI moderation" (not implemented) |
| 7 | `routes_inventory.md:118-123`, `README.md:60-64` | Messaging (DM + group), attachments | Personal phone numbers shared; no audit trail | In-network messaging with file sharing and audit trail | Code, UI, DB, tests | Safe | Slide 12 | Follow-up | Chat demo | Features grid | Scope of work | "Everyone uses WhatsApp" | N/A | "Messages stay inside your platform with connection-based access" | "End-to-end encrypted" (not claimed; use "private storage with signed URLs") |
| 8 | `routes_inventory.md:130-148`, `README.md:65-70` | Admin dashboard, user/content mgmt, CSV export | No visibility; manual data management | Full admin governance with approval queues, logs, and CSV export | Code, UI, DB, tests | Qualified | Slide 13 | Cold email 7 | Admin walkthrough | Trust section | Implementation plan | "Who manages it?" | N/A | "Admin dashboard for approvals, logs, and data export" | "Real-time analytics" (mock data present) |
| 9 | `P4_09_PUBLIC_SALES_DEMO_READINESS.md` | E2E smoke tests pass 26/26 | Fear of broken software | 428 E2E tests verify critical flows before every deployment | Test suite, CI config | Safe | Slide 14 | Warm email | N/A | Trust section | Quality assurance | "How do we know it works?" | N/A | "428 automated tests verify login, jobs, messaging, and admin flows" | "Zero-defect guarantee" (unsafe) |
| 10 | `README.md:228-239`, `FEATURES_STATUS.md:230-251` | RLS policies, private storage, auth checks | Data security concerns | Row-Level Security on all tables; private storage with signed URLs | Schema, migrations, code | Safe | Slide 13 | Objection 8 | Security settings | Trust section | Security section | "Is data secure?" | N/A | "Your data lives in PostgreSQL with row-level access control" | "Bank-grade security" (unsafe) |
| 11 | `README.md:77-80`, `FEATURES_STATUS.md:162-174` | Data export request, activity logging | RTI requests, accreditation audits | Data export and activity audit trail built in | Code, DB | Qualified | Slide 13 | Objection 16 | Security settings | Trust section | Compliance section | "Can this help NAAC?" | N/A | "Activity logs and data exports support institutional reporting" | "NAAC-ready compliance" (unsafe) |
| 12 | `DEMO_SCRIPT.md` | AI features (Profile Genie, Career Fit, etc.) | Differentiation, student communication anxiety | Optional AI layer for profile help, career fit, and communication coaching | Code exists | Caution | Optional slide | N/A | Only if configured | Optional section | Add-on discussion | "We don't need AI" | N/A | "AI-assisted features activate with a simple API key configuration" | "AI-powered mentorship matching" (feature dropped) |
| 13 | `landing-page/src/components/sections/CaseStudy.tsx` | AMET case study narrative | Social proof | Proven at AMET University with engagement and placement improvements | Landing page code only | Caution | Slide 15 | Case study email | N/A | Case study section | References | "Who else uses this?" | If validated | "Referenced in our case study narrative" | "40% engagement increase at AMET" (needs client validation) |
| 14 | `README.md:254-267` | Overall completion 72%, core 90% | Fear of incomplete software | Core platform is production-ready; advanced features in development | README, docs | Safe | Slide 16 | Follow-up | Honesty moment | Footer | Transparency | "Is this ready?" | N/A | "Core modules are production-ready. Roadmap is transparent." | "100% complete" (unsafe) |
| 15 | `landing-page/src/components/sections/Hero.tsx:44` | "Proven at AMET. Ready for yours." | Trust, social proof | Built for Indian universities | Landing page | Caution | Slide 1 | Cold open | N/A | Hero | N/A | "Why you?" | N/A | "Designed for Indian higher education institutions" | "India's #1 alumni platform" (unsafe) |
| 16 | `schema.sql` + migrations | PostgreSQL + Supabase backend | IT admin trust | Built on PostgreSQL with modern React frontend | Code | Safe | Slide 13 | Objection 8 | N/A | Technology section | Architecture | "What is the tech stack?" | N/A | "React frontend + PostgreSQL backend. No server maintenance for you." | "Enterprise-grade cloud infrastructure" (unsafe) |
| 17 | `frontend/tests/e2e/` | 428 E2E tests, Playwright CI | Quality assurance | Continuously tested across Chromium, Firefox, and mobile Chrome | Test code, GitHub Actions | Safe | N/A | Warm email | N/A | Trust section | QA report | "How do we know it won't break?" | N/A | "Automated tests run on every code change" | "Never breaks" (unsafe) |
| 18 | `README.md:81-90` | Provider-dependent features | Expectation management | Email, calendar, and AI features require optional provider configuration | README | Safe | N/A | Follow-up after demo | N/A | FAQ | Implementation | "What about emails?" | N/A | "Email notifications activate when you configure SendGrid or SMTP" | "Full email automation included" (unsafe) |
| 19 | `README.md:71-75` | In-app notifications | Communication fatigue | Real-time in-app notifications with user preferences | Code, UI, DB | Safe | Slide 12 | N/A | Notification demo | Features grid | N/A | "We don't want to spam" | N/A | "Users control what they receive. One notification center." | "Smart AI digest" (requires Groq config) |
| 20 | `routes_inventory.md:130-148` | CSV import/export | Data migration fear | Import your existing alumni data. Export anytime. No lock-in. | Code, UI, DB | Safe | Slide 14 | Objection 9 | Admin CSV page | FAQ | Implementation | "Can we import our data?" | N/A | "CSV import and export tools are built in" | "Instant data migration" (unsafe; depends on data quality) |

---

## Risk Summary

| Risk Level | Count | Examples |
|------------|-------|----------|
| **Safe** | 11 | Approval workflow, directory, groups, messaging, E2E tests, RLS, CSV export, stack transparency, in-app notifications |
| **Qualified** | 6 | Jobs (offer letter gap), mentorship (scheduling gap), events (reminder gap), admin (mock data gap), data export (UI gap), AI (config gap) |
| **Caution** | 3 | AMET case study stats, AI features without config, "India's #1" type claims |
| **Unsafe** | 0 | — |

---

## Master Sales Intelligence Database Usage Guide

1. **Before any sales call:** Check this matrix for the buyer persona and pick 3-5 safe claims.
2. **During demo:** Reference proof sources if asked ("This is verified by 428 automated tests").
3. **In proposals:** Use only Safe and Qualified claims. Label Qualified claims with "requires configuration" or "partial."
4. **On website:** Use Safe claims in hero and features. Use Caution claims only if validated.
5. **In emails:** Lead with Safe claims. Use buyer pain first, then feature, then proof.
