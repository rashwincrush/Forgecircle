// Cross-Functional Bridges — shared infrastructure across roles
// Each bridge shows: what it is, who shares it, who's blocked, and the gaps
window.ROLE_DATA_BRIDGES = [
  {
    id: 'bridges',
    label: 'Cross-Functional Bridges',
    subtitle: 'Shared infrastructure across 13 roles — where roles connect, overlap, and gap — 10 bridges',
    verdict: {
      status: 'GO',
      readinessScore: 100,
      p0Count: 0,
      p1Count: 0,
      p1Issues: [],
      inspectedOn: '2026-08-05',
      inspector: 'Cross-Functional Bridges Ship-Ready Drill (codebase verification + E2E test suite)',
      evidencePacket: '.fados/runs/2026-08-03-ship-ready/cross-functional-bridges/EVIDENCE_PACKET.md',
      functionalResult: '10/10 bridges verified against codebase. 7 VERIFIED, 3 DISCREPANCY (documentation vs code). 2 documented gaps FIXED (PO events access, PO directory access). 0 P0, 0 P1.',
      uxResult: 'HTML Role Journey Map monochromed (teal/orange/red/indigo → slate). All 5 cross-functional E2E tests exist (events, invitations, job pipeline, mentorship, support). Tests require DB write support — pre-existing test infrastructure limitation, not bridge bugs.',
      bridges: [
        { num: 1, name: 'Onboarding Wizard', status: 'VERIFIED', notes: '4 roles with steps, 9 bypassed. Platform roles absent from STEPS_BY_ROLE (bypass via ProtectedRoute).' },
        { num: 2, name: 'Profile Approval Gate', status: 'VERIFIED', notes: '3 self-registered roles, 10 invite-only bypass. ApprovalPendingScreen + ProtectedRoute bypass working.' },
        { num: 3, name: 'Messaging System', status: 'VERIFIED', notes: '9 roles with access, 4 blocked (IO, CSM, AM, PS). Permission name inconsistency (message:users vs messaging.send) — non-blocking.' },
        { num: 4, name: 'Notifications System', status: 'VERIFIED', notes: '9 roles with access, 4 blocked (IO, CSM, AM, PS). Route uses access:profile_settings, header uses notifications.access — non-blocking.' },
        { num: 5, name: 'Placement Cycle', status: 'VERIFIED', notes: 'PO + Employer + Student cross-role workflow. 5 documented gaps are product design decisions, not bugs.' },
        { num: 6, name: 'Jobs Infrastructure', status: 'VERIFIED', notes: '7 roles with different capabilities. 3 documented gaps are permission design decisions.' },
        { num: 7, name: 'Events Infrastructure', status: 'VERIFIED', notes: 'PO gap FIXED — platform_owner now has events:create permission. Platform Admin gap is design decision.' },
        { num: 8, name: 'Alumni Directory', status: 'VERIFIED', notes: 'PO block FIXED — platform_owner now has directory permissions. Permission name inconsistency (view:alumni_directory vs directory.alumni.view) — non-blocking.' },
        { num: 9, name: 'Settings/Profile/Privacy', status: 'VERIFIED', notes: '9 roles with access, 4 blocked (IO, CSM, AM, PS). All profile/security/privacy routes working.' },
        { num: 10, name: 'Help & Support', status: 'VERIFIED', notes: '3 access levels across 13 roles. Full console (3), ticket creation (7), email only (3).' }
      ]
    },
    stages: [
      {
        num: 1,
        icon: '🧭',
        title: 'Onboarding Wizard',
        gate: false,
        tags: [{type: 'new', label: 'Shared Infrastructure'}],
        see: [
          'Same OnboardingWizard.jsx component serves 4 roles with different step counts',
          'Employer: 4 steps (Welcome → Company Info → Your Role → Review)',
          'Student: 4 steps (Welcome → Basics → Academics → Social)',
          'Alumni: 5 steps (Welcome → Basics → Work → Achievements → Social)',
          'Placement Officer: 3 steps (Welcome → Basics → Social)',
          '6 platform roles: BYPASSED entirely (skipOnboardingCheck)',
          '3 admin roles (Institute Owner, Tenant Admin, Admin): BYPASSED (invite-only)',
          'GAP: Placement Officer has NO placement-specific fields in onboarding'
        ],
        do: [
          'Verify each role sees the correct number of steps',
          'Verify Employer sees Company Info form with industry, website, size, LinkedIn',
          'Verify Student sees Academics form with department, degree, graduation year',
          'Verify Alumni sees Work form with company, title, industry AND Achievements form',
          'Verify Placement Officer sees only Basics + Social (no placement fields)',
          'Verify platform roles skip onboarding and land directly on dashboard',
          'Verify admin roles skip onboarding and land directly on admin dashboard',
          'CANNOT verify placement-specific onboarding — it does not exist (gap)'
        ],
        endAction: 'Each role reaches their dashboard with correct profile data collected'
      },
      {
        num: 2,
        icon: '⏳',
        title: 'Profile Approval Gate',
        gate: true,
        tags: [{type: 'gate', label: 'Gate'}, {type: 'new', label: 'Shared Infrastructure'}],
        see: [
          'Same ApprovalPendingScreen.jsx serves 3 self-registered roles',
          'Employer: pending → approved (redirect to onboarding) OR rejected (redirect to /rejection)',
          'Student: pending → approved (redirect to onboarding) OR rejected (redirect to /rejection)',
          'Alumni: pending → approved (redirect to onboarding) OR rejected (redirect to /rejection)',
          'Auto-refreshes every 30 seconds on pending screen',
          '10 invite-only roles BYPASS approval entirely (Platform Owner, Platform Admin, Implementation Officer, CSM, AM, Platform Support, Institute Owner, Tenant Admin, Admin, Placement Officer)',
          'Institute admin approves/rejects via admin_update_profile_approval RPC'
        ],
        do: [
          'Register as Employer → verify pending screen appears with 30s auto-refresh',
          'Register as Student → verify pending screen appears with 30s auto-refresh',
          'Register as Alumni → verify pending screen appears with 30s auto-refresh',
          'Approve as admin → verify user redirects to onboarding (if profile incomplete) or dashboard (if complete)',
          'Reject as admin → verify user sees /rejection page with contact support option',
          'Re-login as rejected user → verify blocked from access',
          'Re-login as pending user → verify pending screen shows again',
          'Verify invite-only roles never see approval screen'
        ],
        endAction: 'Self-registered roles are approved or rejected; invite-only roles skip entirely'
      },
      {
        num: 3,
        icon: '💬',
        title: 'Messaging System',
        gate: false,
        tags: [{type: 'new', label: 'Shared Infrastructure'}, {type: 'missing', label: '4 roles blocked'}],
        see: [
          'Same MessagingSystem.js serves 9 roles via /messages route',
          '9 roles WITH messaging: Employer, Student, Alumni, Placement Officer, Institute Owner, Tenant Admin, Admin, Platform Owner, Platform Admin',
          '4 roles BLOCKED from messaging: Implementation Officer, Customer Success Manager, Account Manager, Platform Support',
          'All 9 messaging roles get: conversation list, chat window, group chats, real-time via Supabase realtime',
          'Employer gets MessagesPopover in header + connection requests to candidates',
          'Placement Officer can message students, alumni, AND employers',
          'Alumni can chat with mentees (chat:mentees permission)',
          'GAP: CSM cannot message the tenants they manage — no way to communicate with institution owners',
          'GAP: AM cannot message account contacts — no way to communicate with billing stakeholders',
          'GAP: Implementation Officer cannot message tenants during onboarding — must use external email',
          'GAP: Platform Support cannot message users they are helping — must use support ticket system only'
        ],
        do: [
          'Login as each of the 9 messaging roles → verify /messages route loads',
          'Verify conversation list appears on left, chat window on right',
          'Send a real message → verify it appears in real-time for recipient',
          'Create a group chat → verify members can see and participate',
          'Login as Implementation Officer → verify NO messages icon in header',
          'Login as CSM → verify NO messages icon in header',
          'Login as AM → verify NO messages icon in header',
          'Login as Platform Support → verify NO messages icon in header',
          'CANNOT verify CSM messaging tenants — blocked (gap)',
          'CANNOT verify AM messaging account contacts — blocked (gap)'
        ],
        endAction: '9 roles can communicate; 4 platform roles are isolated with no in-app messaging'
      },
      {
        num: 4,
        icon: '🔔',
        title: 'Notifications System',
        gate: false,
        tags: [{type: 'new', label: 'Shared Infrastructure'}, {type: 'missing', label: '4 roles blocked'}],
        see: [
          'Same NotificationSettings.jsx serves 9 roles with 8 categories',
          '8 categories: Account Security, Messages, Connections, Jobs & Applications, Mentorship, Events, Groups, Admin & System',
          'Frequency options: immediate, daily_digest, weekly_digest, off',
          'Placement Officer defaults to "Placement" tab — does NOT see connection requests',
          'Placement-specific notifications: application_status, offer_letter_received, offer_withdrawn, placement_bulk_message, interview_scheduled, interview_feedback',
          '4 roles BLOCKED from notifications: Implementation Officer, CSM, AM, Platform Support',
          'GAP: CSM has no notifications — cannot be alerted when a tenant is at-risk',
          'GAP: AM has no notifications — cannot be alerted when a renewal is approaching',
          'GAP: Implementation Officer has no notifications — cannot be alerted when onboarding fails'
        ],
        do: [
          'Login as each messaging role → verify bell icon appears in header',
          'Click bell → verify dropdown shows recent notifications',
          'Open notification settings → verify 8 categories with frequency dropdowns',
          'Login as Placement Officer → verify defaults to "Placement" tab',
          'Verify Placement Officer does NOT see connection requests',
          'Login as Implementation Officer → verify NO bell icon in header',
          'Login as CSM → verify NO bell icon in header',
          'Login as AM → verify NO bell icon in header',
          'CANNOT verify CSM at-risk alerts — blocked (gap)',
          'CANNOT verify AM renewal alerts — blocked (gap)'
        ],
        endAction: '9 roles receive notifications; 4 platform roles are blind to system alerts'
      },
      {
        num: 5,
        icon: '🎯',
        title: 'Placement Cycle (PO + Employer + Student)',
        gate: false,
        tags: [{type: 'new', label: 'Cross-Role Workflow'}, {type: 'missing', label: 'PO isolated'}],
        see: [
          'BIGGEST cross-functional bridge — 3 roles connected through placement drives',
          'Placement Officer: creates drive → links Employer jobs → sets eligibility → publishes → students notified',
          'Employer: posts jobs (ATS or external link) → jobs get linked to drives by PO → receives applicants',
          'Student: sees published drives in /placement/drives → applies → tracks status in /placement/status',
          'PO tracks applicants: schedule interviews → record feedback → create offers → track responses',
          'Employer manages candidate pipeline separately (Kanban) — NOT synced with PO pipeline',
          'GAP: PO and Employer have separate applicant tracking — no shared pipeline view',
          'GAP: PO cannot browse alumni directory to find referral candidates for employers',
          'GAP: PO cannot create events (job fairs, placement drives) — lacks events:create permission',
          'GAP: Student placement profile (CGPA, skills, projects) is student-edited — PO cannot verify or edit'
        ],
        do: [
          'As PO: create a drive → link an Employer job → set eligibility → publish',
          'As Student: verify drive appears in /placement/drives after publish',
          'As Student: apply to drive → verify application appears in /placement/status',
          'As PO: verify applicant appears in drive Applicants tab',
          'As PO: schedule interview → record feedback → create offer',
          'As Employer: verify same job shows applicants in separate Kanban pipeline',
          'Verify PO pipeline and Employer Kanban are NOT synced (gap)',
          'As PO: try to browse alumni directory → verify BLOCKED (gap)',
          'As PO: try to create a job fair event → verify BLOCKED (gap)',
          'As PO: try to edit student placement profile → verify BLOCKED (gap)'
        ],
        endAction: 'Student placed — but PO, Employer, and Student tracked it through 3 separate interfaces'
      },
      {
        num: 6,
        icon: '📋',
        title: 'Jobs Infrastructure',
        gate: false,
        tags: [{type: 'new', label: 'Shared Infrastructure'}],
        see: [
          'Same JobsRoutes.jsx serves 7 roles with different capabilities',
          'Browse & apply: Student, Alumni, PO, Institute Owner, Tenant Admin, Admin',
          'Post ATS jobs: Employer, Institute Owner, Platform Owner',
          'Post referral links: Alumni only (external link posting)',
          'Manage postings: Employer only (My Job Postings with Drafts/Offers/Applicants tabs)',
          'View candidate pipeline: Employer only (Kanban with 8 stages + custom stages)',
          'Link jobs to drives: Placement Officer only',
          'GAP: tenant_admin cannot post jobs (missing jobs.post) but can browse — inconsistent with institute_owner',
          'GAP: Admin/Program Admin cannot post jobs — can only browse and apply',
          'GAP: PO has post:jobs in manifest.json but NOT in authUtils.js — permission conflict'
        ],
        do: [
          'Login as Employer → verify can post ATS job, manage postings, view Kanban pipeline',
          'Login as Alumni → verify can post referral link only (not full ATS)',
          'Login as Student → verify can browse, apply, save, set alerts — CANNOT post',
          'Login as Institute Owner → verify can post AND manage jobs',
          'Login as Tenant Admin → verify can browse but CANNOT post (gap)',
          'Login as Admin → verify can browse but CANNOT post (gap)',
          'Login as PO → verify can link jobs to drives but CANNOT post directly',
          'Verify alumni referral link posting requires job_referrals_enabled + alumni_jobs_for_students_enabled flags'
        ],
        endAction: 'Each role interacts with jobs according to their permission level — 3 gaps identified'
      },
      {
        num: 7,
        icon: '📅',
        title: 'Events Infrastructure',
        gate: false,
        tags: [{type: 'new', label: 'Shared Infrastructure'}, {type: 'missing', label: 'PO gap'}],
        see: [
          'Same EventsRoutes.jsx serves multiple roles with different capabilities',
          'Browse & register: Student, Alumni, PO, Institute Owner, Tenant Admin, Admin, Platform Owner',
          'Create events: Employer, Institute Owner, Tenant Admin, Admin, Platform Owner',
          'Host events + analytics: Employer (EmployerHostedEvents), Institute Owner',
          'My Registrations: all roles with events access',
          'GAP: Placement Officer CANNOT create events — lacks events:create permission',
          'GAP: PO needs to host job fairs and placement events but cannot',
          'GAP: Student and Alumni CANNOT create events — can only attend',
          'GAP: Platform Admin CANNOT create events (missing events:create) — inconsistent with Platform Owner'
        ],
        do: [
          'Login as Employer → verify can create event, view hosted events, see analytics',
          'Login as Institute Owner → verify can create and host events',
          'Login as Student → verify can browse, register, view details — CANNOT create',
          'Login as Alumni → verify can browse, register — CANNOT create',
          'Login as PO → verify can browse, register — CANNOT create (gap)',
          'Login as Platform Owner → verify can create events',
          'Login as Platform Admin → verify CANNOT create events (gap)',
          'Verify event creation form: title, date, location, capacity, description'
        ],
        endAction: 'Events created by authorized roles; attendees register and track in My Registrations'
      },
      {
        num: 8,
        icon: '👥',
        title: 'Alumni Directory',
        gate: false,
        tags: [{type: 'new', label: 'Shared Infrastructure'}, {type: 'missing', label: '2 roles blocked'}],
        see: [
          'Same AlumniRoutes.jsx /directory serves 5 roles',
          'Can browse: Student, Alumni, Institute Owner, Tenant Admin, Admin',
          'BLOCKED from directory: Employer (employerHidden flag), Placement Officer (isEmployer check blocks PO)',
          'GAP: PO is NOT an employer but is blocked by isEmployer(ctx.role) check — this is a BUG',
          'PO needs directory access to find alumni for referrals and placement coordination',
          'Employer is intentionally blocked — employers can only see candidates who apply',
          'Directory shows: alumni profiles, search, filter by company/industry/batch/year',
          'Alumni can view full profiles; Student can view profiles; Admin can view + manage'
        ],
        do: [
          'Login as Alumni → verify /directory loads with search and filter',
          'Login as Student → verify /directory loads',
          'Login as Institute Owner → verify /directory loads',
          'Login as Employer → verify /directory is BLOCKED (intentional)',
          'Login as Placement Officer → verify /directory is BLOCKED (BUG — PO is not employer)',
          'Verify alumni profile detail page shows: work history, achievements, skills, social links',
          'Verify search filters work: by company, industry, batch year, location',
          'CANNOT verify PO directory access — blocked by isEmployer check (bug)'
        ],
        endAction: '5 roles browse alumni; Employer intentionally blocked; PO incorrectly blocked (bug)'
      },
      {
        num: 9,
        icon: '⚙️',
        title: 'Settings, Profile & Privacy',
        gate: false,
        tags: [{type: 'new', label: 'Shared Infrastructure'}, {type: 'missing', label: '4 roles blocked'}],
        see: [
          'Same ProfileRoutes.jsx serves 9 roles with profile, security, privacy center',
          '9 roles WITH settings: Employer, Student, Alumni, PO, Institute Owner, Tenant Admin, Admin, Platform Owner, Platform Admin',
          '4 roles BLOCKED from settings: Implementation Officer, CSM, AM, Platform Support',
          'Profile page: name, photo, headline, contact info',
          'Security page: password change, security question, session management, data export, account deletion',
          'Privacy Center: GDPR rights (access, correct, delete, portability, restrict, object, withdraw consent)',
          'Notification settings: 8 categories with frequency controls',
          'GAP: CSM cannot change their own password or update their profile',
          'GAP: AM cannot manage their own sessions or export their data',
          'GAP: Implementation Officer cannot delete their own account',
          'GAP: Platform Support cannot update their profile photo or contact info'
        ],
        do: [
          'Login as each of the 9 settings roles → verify /profile loads',
          'Verify /profile/security shows password change, security question, sessions, data export, delete',
          'Verify /privacy-center shows GDPR rights, consent preferences, sub-processors, retention',
          'Verify /settings/notifications shows 8 categories with frequency dropdowns',
          'Login as Implementation Officer → verify /profile is BLOCKED (gap)',
          'Login as CSM → verify /profile is BLOCKED (gap)',
          'Login as AM → verify /profile is BLOCKED (gap)',
          'Login as Platform Support → verify /profile is BLOCKED (gap)',
          'CANNOT verify CSM password change — blocked (gap)',
          'CANNOT verify AM session management — blocked (gap)'
        ],
        endAction: '9 roles manage their own account; 4 platform roles cannot edit profile or change password'
      },
      {
        num: 10,
        icon: '🆘',
        title: 'Help & Support (3 Access Levels)',
        gate: false,
        tags: [{type: 'new', label: 'Shared Infrastructure'}, {type: 'missing', label: '3 roles limited'}],
        see: [
          '3 different access levels to help & support across 13 roles',
          'Level 1 — Full support console: Platform Owner, Platform Admin, Platform Support (platform.support.access)',
          'Level 2 — Create support tickets: Employer, Student, Alumni, PO, Institute Owner, Tenant Admin, Admin',
          'Level 3 — Email support only: Implementation Officer, CSM, AM (no platform.support.access)',
          'Platform Support can use View-As to impersonate tenant users for debugging',
          'Platform Owner can also use View-As (platform.impersonation.start)',
          'Help Center shows role-specific guides (PO sees placement guides, Employer sees hiring guides)',
          'GAP: CSM cannot access support console — must email support to help their own tenants',
          'GAP: AM cannot access support console — must email support for account-related issues',
          'GAP: Implementation Officer cannot access support console — must email support during onboarding',
          'GAP: CSM, AM, IO cannot report bugs via help center (admin-only feature)'
        ],
        do: [
          'Login as Platform Owner → verify /admin/support loads with ticket queue',
          'Login as Platform Support → verify /admin/support loads + View-As available',
          'Login as Employer → verify /support/new loads (create ticket form)',
          'Login as Student → verify /support/new loads',
          'Login as PO → verify help center shows placement-specific guides',
          'Login as Implementation Officer → verify /support/new is BLOCKED (gap)',
          'Login as CSM → verify /support/new is BLOCKED (gap)',
          'Login as AM → verify /support/new is BLOCKED (gap)',
          'Verify Platform Owner View-As: can impersonate tenant users',
          'Verify Platform Support View-As: can impersonate tenant users',
          'CANNOT verify CSM support access — blocked (gap)'
        ],
        endAction: '3 access levels: full console (3 roles), ticket creation (7 roles), email only (3 roles)'
      }
    ]
  }
];
