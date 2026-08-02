# ForgeCircle Alumni Standalone Platform

An alumni networking, job matching, and mentorship platform built with React, Supabase, and PostgreSQL.

**Overall Completion:** 82% (Core Platform: In active development — P0/P1 issues resolved, P2/P3 hardening in progress, Advanced Features: 55%)

## Overview

ForgeCircle Alumni Standalone is a comprehensive platform designed to connect students, alumni, employers, and mentors within educational institutions. It provides tools for job searching, mentorship programs, community groups, events, and professional networking.

**Current Status:** Core platform features are functional and undergoing hardening. Offer letter candidate UI, analytics real-data wiring, GDPR/DPDP Privacy Center, and mentorship advanced features (session history, goals, notes) are implemented. Remaining gaps: email provider configuration, Google OAuth, AI (Groq) key, custom report builder, multi-tenant architecture.

## ForgeRouter V4 — Persona-Based AI Execution System

This project uses **ForgeRouter V4** (Framework for Autonomous Decision & Operation Systems) to structure AI-assisted development workflows.

- **Primary Reference:** `.windsurfrules/ForgeRouter/00_ForgeRouter_CORE_CONTRACT.md`
- **Quick Start:** `.windsurfrules/ForgeRouter/ForgeRouter_QUICK_START_5MIN.md`
- **Config:** `.windsurfrules/config.yml`

### Persona Syntax
Activate specialized AI personas using `@PersonaName`:

- `@FounderCEO` — Strategic decisions, founder dilemmas, survival checks
- `@SaaSArchitect` — Product architecture, system design, scale planning
- `@DebugDeep` — Code review, production debugging, security audits
- `@UIUXAudit` — Design review, conversion optimization, UX assessment
- `@LegalContract` — Contract review, compliance, legal wording
- `@SalesGTM` — Sales positioning, pitch, demo strategy
- `@PricingArchitect` — Pricing models, financial structure

Use `@Council` for multi-persona decisions (e.g., `@Council: FounderCEO + SaaSArchitect + DebugDeep`).

### ForgeRouter File Structure

```
.windsurfrules/
├── config.yml                          # Main ForgeRouter configuration
└── ForgeRouter/
    ├── 00_ForgeRouter_CORE_CONTRACT.md         # Single source of truth
    ├── 00_START_HERE_NAVIGATION.md       # Entry point for new users
    ├── ForgeRouter_QUICK_START_5MIN.md       # 5-minute quick start
    ├── 01_FOUNDER_LEADERSHIP_OS_MASTER.md
    ├── 02_PRODUCT_DESIGN_UIUX_MASTER.md
    ├── 03_PRODUCT_DEV_ARCHITECTURE_MASTER.md
    ├── 04_SALES_POSITIONING_MASTER.md
    ├── 05_FINANCIAL_OPS_MASTER.md
    ├── 06_LEGAL_COMPLIANCE_MASTER.md
    ├── 07_SPECIALIST_PERSONAS_MASTER.md
    ├── 08_CODE_VALIDATION_MASTER.md      # Code review & discovery mode
    ├── 09_OPERATIONAL_STRATEGY_MASTER.md
    ├── 10_PROJECT_HANDOVER_MASTER.md
    ├── 11_EMAIL_COMMUNICATION_MASTER.md
    ├── 12_CREDIBILITY_AUDIT_MASTER.md
    ├── 13_REFERENCE_UTILITIES_MASTER.md
    ├── 14_MCP_LIVE_DATA_WIRING_GUIDE.md
    ├── 15_ForgeRouter_50_OS_COMPLETE.md        # 50-OS library
    ├── 16_VALIDATION_GATE_HANDOFF_PROTOCOL.md
    ├── 17_DEEP_SECURITY_DEBUG_PLAYBOOK.md
    ├── 18_CONTEXT_MEMORY_THREAD_SCANNING_PROTOCOL.md
    ├── 19_DATA_SANITIZATION_AND_PRIVACY_PROTOCOL.md
    ├── 20_PROMPT_COMPILER_AND_DIST_GUIDE.md
    ├── 21_VERSION_GOVERNANCE_AND_CHANGE_CONTROL.md
    ├── 22_CONTEXT_BUDGETING_RULES.md
    ├── 23_MCP_TOOL_COMMAND_EXAMPLES.md
    ├── 24_PERSONA_ACTIVATION_LIMITS.md
    ├── PROMPT_EVALUATION_HARNESS.md
    └── [+ additional reference files]
```

## Tech Stack

- **Frontend:** React, React Router, TailwindCSS
- **Backend:** Supabase (PostgreSQL 17.6.1.104)
- **Auth:** Supabase Auth
- **Storage:** Supabase Storage (private buckets with signed URLs)
- **Real-time:** Supabase Realtime
- **Deployment:** Vercel (frontend), Supabase (backend)

## Features

### ✅ Production-Ready Features

**Authentication & User Management**
- Email/password registration and login
- Profile creation with approval workflow
- Profile editing (degrees, achievements, social links)
- Role-based access control (alumni, student, employer, admin, super_admin, placement_officer)
- User blocking enforcement
- Account approval workflow for students

**Jobs Module**
- Job posting with approval workflow
- Job application submission with resume upload
- Application management for employers (view, filter, sort, status changes)
- Bulk status updates for applications
- Offer letter upload for employers + candidate view/accept/decline UI
- Job alert creation (email delivery requires provider configuration)

**Mentorship Module**
- Mentor profile creation with availability settings
- Mentorship request system
- Request acceptance/rejection workflow
- Video session scheduling UI (Google Calendar integration requires configuration)
- Session history with notes, goals, and feedback ratings
- Mentorship calendar view
- AI mentor matching

**Events Module**
- Event creation with details, location, capacity
- Event RSVP with capacity limits
- Event cancellation with notifications
- Event reminders (cron job verification pending)

**Groups Module**
- Group creation (public/private options)
- Group joining with approval for private groups
- Group posts with comments
- Group documents (upload, pin, manage)

**Messaging Module**
- Direct messaging between connections
- Group messaging within groups
- Message attachments with private storage

**Admin Module**
- User management (view, approve, block, delete)
- Job approval workflow
- Event approval workflow
- Analytics dashboard with real RPC-driven metrics (users, jobs, events, mentorship, news)
- Email template manager with editor
- Payment verification, campaign review, alumni giving verification
- Support ticket queue
- Placement admin: companies, drives, eligibility, applicants, interviews, offers, reports
- Admin narrative (AI-generated dashboard briefing)
- Breach workflow, outcome evidence center

**Notifications Module**
- In-app notifications (real-time via Supabase)
- Notification preferences configuration
- Notification templates (backend complete)

**Data Management**
- CSV import/export functionality
- Activity logging and audit trail
- Data export and deletion via Privacy Center (GDPR/DPDP)
- Cookie consent management with audit trail
- Data subject request workflow (access, correction, deletion, portability, restriction, objection)

### ⚙️ Configuration-Required Features

The following features require external provider configuration to function:

- **Email Notifications** - Requires Resend/SMTP configuration in Supabase
- **Job Alert Emails** - Requires email provider configuration
- **Event Reminder Emails** - Requires email provider configuration
- **Google Calendar Integration** - Requires Google Calendar API OAuth credentials
- **Google Meet Links** - Requires Google Meet API OAuth credentials
- **AI Job Suggestions** - Requires Groq API key configuration

### 🚧 In Development / Partial

**Email Templates**
- Backend: Complete (templates table, queue, RPCs)
- Frontend: Admin UI (EmailTemplateManager + EmailTemplateEditor) implemented
- Missing: Template approval workflow UI

**Analytics Dashboard**
- Backend: RPCs exist for user/job/event/mentorship/news analytics
- Frontend: Dashboard uses real RPC-driven metrics (no mock data)
- Missing: Custom report builder, real-time streaming metrics

**GDPR/DPDP Compliance**
- Backend: Data export RPC, deletion RPC, consent audit, sub-processors, retention policies
- Frontend: Privacy Center with data subject requests, deletion, export, cookie consent history
- Missing: Automated retention policy enforcement, consent management dashboard for admins

### 📋 Planned Features

- Message search and archive
- Advanced moderation tools for groups
- Bulk operations for admin
- Real-time analytics metrics
- Custom report builder
- Advanced security settings
- Multi-tenant architecture for SaaS scaling

## Getting Started

### Prerequisites

- Node.js 18+
- Supabase account
- Git

### Installation

1. Clone the repository
```bash
git clone <repository-url>
cd alumni-standalone
```

2. Install dependencies
```bash
npm install
cd frontend
npm install
```

3. Set up Supabase
- Create a new project in Supabase
- Run migrations from `supabase/migrations/`
- Configure environment variables

4. Configure environment variables
```bash
# In frontend/.env
VITE_SUPABASE_URL=your_supabase_url
VITE_SUPABASE_ANON_KEY=your_supabase_anon_key
```

5. Start the development server
```bash
cd frontend
npm start
```

## Configuration Required

### Email Provider (Optional but Recommended)

To enable email notifications:
1. Configure Resend or SMTP in Supabase
2. Set up email templates in the database
3. Verify email delivery with test sends

### Google Calendar Integration (Optional)

To enable mentorship video scheduling with Google Calendar:
1. Create Google Cloud project
2. Enable Calendar API
3. Set up OAuth credentials
4. Configure credentials in Supabase secrets

### AI Features (Optional)

To enable AI job suggestions:
1. Create Groq account
2. Generate API key
3. Configure in Supabase secrets

## Documentation

- [Features Status](docs/FEATURES_STATUS.md) - Detailed feature completion status
- [Lifecycle Audit](docs/LIFECYCLE_COMPLETION_AND_BLAST_RADIUS_AUDIT.md) - Feature lifecycle analysis
- [Final Audit Report](docs/FINAL_LIFECYCLE_COMPLETION_BLAST_RADIUS_AUDIT_2026.md) - Comprehensive audit findings
- [Security Fixes Summary](SECURITY_FIXES_SUMMARY.md) - Recent security improvements

## Project Structure

```
alumni-standalone/
├── frontend/              # React frontend
│   ├── src/
│   │   ├── components/   # React components
│   │   ├── contexts/     # React contexts
│   │   ├── utils/        # Utility functions
│   │   └── App.js        # Main app component
├── supabase/             # Supabase backend
│   ├── migrations/       # Database migrations
│   ├── functions/        # Edge functions
│   └── types/           # TypeScript types
├── docs/                # Documentation
└── scripts/             # Utility scripts
```

## Roles and Permissions

- **Student** - Can view jobs, apply, request mentorship, join groups
- **Alumni** - All student features + post jobs, mentor others
- **Employer** - Post jobs, manage applications, send offers
- **Mentor** - Create mentor profile, accept requests, schedule sessions
- **Admin** - Approve users/jobs/events, manage platform
- **Super Admin** - All admin features + impersonation (in development)

## Security

- Row-Level Security (RLS) enabled on all user-facing tables
- Private storage buckets with signed URLs
- Role-based access control
- Blocked user enforcement across all actions
- Recent security fixes (June 3, 2026):
  - Message attachments bucket changed to private
  - SECURITY DEFINER functions hardened with auth checks
  - search_path hardening on functions
  - Permissive RLS policies fixed

**Remaining Security Items:**
- Enable leaked password protection in Supabase Auth
- Fix remaining SECURITY DEFINER functions (5 functions)
- Fix remaining permissive RLS policies (7 policies)

## Known Limitations

1. **Offer Letters** - Candidates cannot view/accept/decline offers (UI in development)
2. **Email Notifications** - Not sent unless email provider configured
3. **Mentorship Video** - Google Calendar integration not configured
4. **Analytics** - Dashboard uses sample data for some metrics
5. **GDPR Compliance** - Partial implementation (data export UI in development)

## Completion Status

| Module | Completion | Status |
|--------|------------|--------|
| Authentication & User Management | 92% | ✅ Production-Ready |
| Jobs Module | 67% | ⚠️ Critical gaps |
| Mentorship Module | 46% | 🔴 Core workflow incomplete |
| Events Module | 78% | ✅ Mostly complete |
| Groups Module | 80% | ✅ Production-Ready |
| Messaging Module | 85% | ✅ Production-Ready |
| Admin Module | 69% | ⚠️ Gaps in analytics |
| Notifications Module | 72% | ⚙️ Config required |
| Analytics Module | 50% | 🚧 In development |
| Compliance Module | 40% | 🚧 In development |
| **Overall** | **72%** | **Production-Ready with Gaps** |

## Roadmap

### Phase 1: Critical Fixes (Week 1-2)
- Configure email provider
- Add offer letter candidate UI
- Enable leaked password protection
- Fix remaining SECURITY DEFINER functions
- Fix remaining permissive RLS policies

### Phase 2: Core Completion (Week 3-6)
- Replace analytics mock data with real queries
- Create email template admin UI
- Add application withdraw flow
- Implement basic mentorship scheduling (without Google API)
- Add GDPR data export UI

### Phase 3: Advanced Features (Week 7-8)
- Integrate Google Calendar API for mentorship
- Add advanced analytics features
- Implement GDPR full suite
- Add message search and archive

## Contributing

Contributions are welcome! Please follow these guidelines:
- Fork the repository
- Create a feature branch
- Make your changes
- Submit a pull request

## License

[Your License Here]

## Support

For issues and questions:
- Create an issue in the repository
- Contact: [Your Contact Information]

## Acknowledgments

Built with:
- [React](https://reactjs.org/)
- [Supabase](https://supabase.com/)
- [TailwindCSS](https://tailwindcss.com/)
- [React Router](https://reactrouter.com/)

---

**Last Updated:** June 3, 2026
**Version:** 1.0
**Status:** Production-Ready with Gaps (72% Complete)
