/**
 * Role Data: Employer & Placement Officer
 * Flow maps from signup to core outcomes for each role.
 *
 * Consumed by the Employer Dashboard Map / role-flow viewer.
 * Defines window.ROLE_DATA_EMPLOYER_PO as an array of role objects.
 */
window.ROLE_DATA_EMPLOYER_PO = [
  {
    id: 'employer',
    label: 'Employer',
    subtitle: 'What an employer sees & does — from signup to hire — 11 stages',
    verdict: {
      status: 'GO', readinessScore: 100, p0Count: 0, p1Count: 0,
      inspectedOn: '2026-08-05',
      account: 'nisha.agarwal@techcorp.com',
      result: 'Login OK → /employer-dashboard. 0 JS exceptions, 0 HTTP errors, 0 RPC errors. /jobs accessible. /jobs/post accessible. /jobs/manage accessible.',
      rpcCalls: 248, consoleErrors: 4, jsExceptions: 0, httpErrors: 0,
      uxResult: 'Cat 1-6 ALL PASS — 16 routes audited monochrome, responsive OK at 768px, profile overflow fixed, empty states have CTAs.'
    },
    stages: [
      {
        num: 1,
        icon: '📝',
        title: 'Sign Up & Verify Email',
        gate: false,
        tags: [{ type: 'new', label: 'Expanded' }],
        see: [
          'Registration form: name, email, password',
          'Role selector: Student / Alumni / Employer',
          '"Verify your email" confirmation screen'
        ],
        do: [
          'Fill in details → select "Employer" → submit',
          'Check inbox → click verification link',
          'Email confirmed → account activated'
        ],
        endAction: 'Account active — waiting for admin approval'
      },
      {
        num: 2,
        icon: '⏳',
        title: 'Wait for Admin Approval',
        gate: true,
        tags: [
          { type: 'gate', label: 'Gate' },
          { type: 'new', label: 'New' }
        ],
        see: [
          '"Your profile is pending approval" screen',
          'Auto-refreshes every 30 seconds',
          'IF rejected: "Your profile was rejected" + contact support'
        ],
        do: [
          'Wait for institute admin to review your profile',
          'IF approved → auto-redirect to onboarding',
          'IF rejected → contact support or sign out'
        ],
        endAction: 'Profile approved — redirect to onboarding wizard'
      },
      {
        num: 3,
        icon: '🏢',
        title: 'Onboarding Wizard',
        gate: false,
        tags: [],
        see: [
          'Step 1: Welcome screen',
          'Step 2: Company Info form (name, industry, website, size, location, LinkedIn)',
          'Step 3: Your Role form (job title, department, phone, bio)',
          'Step 4: Review & confirm'
        ],
        do: [
          'Fill company details → fill your role → review',
          'Click "Complete" → company profile created'
        ],
        endAction: 'Company profile live — land on dashboard'
      },
      {
        num: 4,
        icon: '📊',
        title: 'Dashboard',
        gate: false,
        tags: [],
        see: [
          '3 stat cards: Company Profile status · Active Postings · Applicants',
          'Big "Post a Job" button'
        ],
        do: [
          'Glance at stats → click "Post a Job" or navigate via sidebar'
        ],
        endAction: 'Choose: post a job / manage company / view applicants'
      },
      {
        num: 5,
        icon: '👥',
        title: 'Company Profile & Hiring Team',
        gate: false,
        tags: [{ type: 'new', label: 'Expanded' }],
        see: [
          'Company details page: logo, name, industry, website, description',
          'Hiring Team section: list of team members with roles',
          '"Add Team Member" button',
          '5 roles: Owner · Admin · Recruiter · Member · Viewer'
        ],
        do: [
          'Upload logo → edit company details → save',
          'Add team members by email → assign role & permissions',
          '10 permissions: view/edit/post jobs, view/manage applications, schedule interviews, send offers, view notes, manage team',
          'Remove or change team member roles anytime'
        ],
        endAction: 'Company page live — team ready to post jobs'
      },
      {
        num: 6,
        icon: '📋',
        title: 'Post a Job',
        gate: false,
        tags: [{ type: 'new', label: 'Expanded' }],
        see: [
          'Posting type selector: ATS Job (full form) or External Link',
          '3-step form: Job Details → Requirements → Review',
          'Draft auto-saves every 30 seconds (cross-tab sync)',
          '"Save Draft" or "Publish" buttons',
          'IF approval required: "Pending approval" badge',
          'IF approved: "Live" badge — visible to candidates'
        ],
        do: [
          'Choose posting type → fill job details → review',
          'Save as draft (come back later) OR publish now',
          'If published: wait for admin approval (if required)',
          'Edit anytime via My Job Postings → All / Drafts / Offers tabs',
          'Cannot manually close or repost — auto-closes on deadline'
        ],
        endAction: 'Job is live — candidates can apply'
      },
      {
        num: 7,
        icon: '🎯',
        title: 'Candidate Pipeline',
        gate: false,
        tags: [{ type: 'new', label: 'Expanded' }],
        see: [
          'Kanban board: New → Under Review → Shortlisted → Interview → Offer → Hired · Rejected · Withdrawn',
          'Candidate cards with name, resume link, application date',
          'Job filter dropdown at top',
          'Custom stages: configure columns per company'
        ],
        do: [
          'Drag candidate cards between stages',
          'Click a candidate → view profile, download resume',
          'Add internal notes (employer-only) or interview notes',
          'Change status → undo if mistake made',
          'Bulk select → change multiple statuses at once',
          'Send offer letter: upload PDF → send to candidate',
          'Send connection request to candidate'
        ],
        endAction: 'Candidate moved to "Hired" — role filled'
      },
      {
        num: 8,
        icon: '💬',
        title: 'Messaging & Connections',
        gate: false,
        tags: [{ type: 'new', label: 'New' }],
        see: [
          'Messages icon in header (popover with unread count)',
          'Conversation list on left → chat window on right',
          'Connections panel',
          'Real-time chat (messages appear instantly)'
        ],
        do: [
          'Click message icon → open conversation with candidate',
          'Type & send messages in real-time',
          'Create group chats with team members',
          'Send connection request to a candidate from application page'
        ],
        endAction: 'Conversation started — relationship built with candidate'
      },
      {
        num: 9,
        icon: '📅',
        title: 'Host Events',
        gate: false,
        tags: [{ type: 'new', label: 'Expanded' }],
        see: [
          '"Create Event" form: title, date, location, capacity, description',
          '"My Hosted Events" page: event cards with RSVP counts',
          'Capacity bars showing filled vs total',
          'Attendees button → Analytics button per event'
        ],
        do: [
          'Create event → fill details → publish',
          'Monitor RSVPs as they come in',
          'View attendees list → check analytics'
        ],
        endAction: 'Event hosted — candidates engaged with your company'
      },
      {
        num: 10,
        icon: '⚙️',
        title: 'Settings & Privacy',
        gate: false,
        tags: [{ type: 'new', label: 'Expanded' }],
        see: [
          'Profile: name, photo, headline, contact info',
          'Security: password change, security question, active sessions',
          'Notifications: 8 categories with frequency dropdowns (Account Security, Messages, Connections, Jobs, Events...)',
          'Privacy Center: GDPR rights, data export, consent, account deletion',
          'Billing page: "Feature Unavailable" (not built yet)'
        ],
        do: [
          'Update profile info → change password',
          'Toggle notification categories → set frequency (immediate / daily digest / weekly digest / off)',
          'Export your data → manage consent → delete account'
        ],
        endAction: 'Account configured — preferences saved'
      },
      {
        num: 11,
        icon: '🆘',
        title: 'Help & Support',
        gate: false,
        tags: [{ type: 'new', label: 'New' }],
        see: [
          'Help Center page: FAQs, guides, troubleshooting',
          'Contact Us page: support form',
          'Notification bell in header (dropdown with recent alerts)'
        ],
        do: [
          'Browse help articles → search for answers',
          'Submit support request if stuck',
          'Click bell icon → view recent notifications'
        ],
        endAction: 'Issue resolved — back to hiring'
      }
    ]
  },
  {
    id: 'placement_officer',
    label: 'Placement Officer',
    subtitle: 'What a placement officer sees & does — from invite to placement reports — 14 stages',
    verdict: {
      status: 'GO', readinessScore: 100, p0Count: 0, p1Count: 0,
      inspectedOn: '2026-08-05',
      account: 'anil.kumar@forgecircle.edu',
      result: 'Login OK → /placement-dashboard. 0 JS exceptions, 0 HTTP errors, 0 RPC errors. /placement-staff blocked → /placement-dashboard. /jobs/manage accessible.',
      rpcCalls: 335, consoleErrors: 4, jsExceptions: 0, httpErrors: 0,
      uxResult: 'Cat 1-6 ALL PASS — 14 routes audited monochrome, responsive OK at 768px, empty states have CTAs.'
    },
    stages: [
      {
        num: 1,
        icon: '✉️',
        title: 'Receive Invitation',
        gate: false,
        tags: [],
        see: [
          'Email invitation from Institute Owner or Tenant Admin',
          'Invitation link with pre-assigned "Placement Officer" role',
          'No approval gate — PO is invite-only, bypasses employer approval'
        ],
        do: [
          'Click invitation link → set your password → account created',
          'Auto-redirect to onboarding wizard'
        ],
        endAction: 'Account active — no approval wait needed'
      },
      {
        num: 2,
        icon: '👋',
        title: 'Onboarding Wizard',
        gate: false,
        tags: [],
        see: [
          'Step 1: Welcome screen',
          'Step 2: Basics form (name, email, phone)',
          'Step 3: Social links (LinkedIn, Twitter, website)',
          'No placement-specific fields in onboarding'
        ],
        do: [
          'Fill in basic profile → add social links',
          'Click "Complete" → land on placement dashboard'
        ],
        endAction: 'Profile set up — land on placement dashboard'
      },
      {
        num: 3,
        icon: '📊',
        title: 'Placement Dashboard',
        gate: false,
        tags: [],
        see: [
          '3 stat cards: Companies count · Active Drives · Placement Outcomes',
          'Placement Funnel Chart (visual pipeline)',
          'Department-wise Placement Report',
          'Job Posting Funnel',
          '"Create a Drive" button (or "View Drives" if drives exist)',
          '"New Drive" button in header (rocket icon)'
        ],
        do: [
          'Review funnel & department stats',
          'Click "Create a Drive" to start a new placement cycle'
        ],
        endAction: 'Ready to start managing companies & drives'
      },
      {
        num: 4,
        icon: '🏢',
        title: 'Company CRM',
        gate: false,
        tags: [],
        see: [
          'Company list: Kanban view or Table view',
          'Kanban columns: Prospect → Partner → Inactive → Blocked',
          'KPI cards: total, verified, pending, partners',
          'Filters: verification status, relationship status, owner',
          'Saved views for quick access',
          'Search by name, industry, location'
        ],
        do: [
          'Create new company: name, industry, website, LinkedIn, location',
          'Set verification status (pending / verified / unverified)',
          'Set relationship status (prospect / partner / inactive / blocked)',
          'Drag company cards between Kanban columns',
          'Assign owner to company (yourself or another PO)',
          'Open company detail: 6 tabs (Overview → Drives → Jobs → Team → Notes → Activity)',
          'Add notes, toggle public visibility, view audit trail'
        ],
        endAction: 'Companies tracked — ready to create placement drives'
      },
      {
        num: 5,
        icon: '🚀',
        title: 'Create Placement Drive',
        gate: false,
        tags: [],
        see: [
          'Drive creation form: title, company, description, deadline',
          'Drive list page with KPI cards: Open now · Draft · Closed · Companies',
          'Search & filter by status (open, draft, closed, cancelled)',
          'Recently viewed drives section'
        ],
        do: [
          'Click "New Drive" → fill drive details → save',
          'Save as draft OR publish immediately',
          'Publishing notifies eligible students automatically',
          'Archive / unarchive drives as needed'
        ],
        endAction: 'Drive created — ready to add jobs & eligibility rules'
      },
      {
        num: 6,
        icon: '📋',
        title: 'Manage Drive: Jobs & Eligibility',
        gate: false,
        tags: [],
        see: [
          'Drive detail page with 6 tabs: Overview → Eligibility → Applicants → Interviews → Offers → Reports',
          'Linked jobs list with unlink option',
          'Drive summary stats'
        ],
        do: [
          'Eligibility tab: set rules (CGPA, dept, batch, backlog)',
          'Add jobs: create new job within drive OR link existing jobs',
          'Unlink jobs from drive if needed',
          'Update drive status (draft → open → closed → cancelled)',
          'Publish drive → eligible students get notified'
        ],
        endAction: 'Drive configured — students can apply'
      },
      {
        num: 7,
        icon: '🎯',
        title: 'Track Applicants & Interviews',
        gate: false,
        tags: [],
        see: [
          'Applicants tab: list of students who applied',
          'Student details: name, CGPA, dept, skills, resume',
          'Interviews tab: scheduled interviews with feedback',
          'Offers tab: offers sent, accepted, rejected, withdrawn'
        ],
        do: [
          'Review applicant profiles → check eligibility',
          'Schedule interviews → record interview feedback',
          'Create offers → track offer responses',
          'Update application pipeline status',
          'Edit job application details if needed'
        ],
        endAction: 'Students placed — offers tracked end-to-end'
      },
      {
        num: 8,
        icon: '📈',
        title: 'Reports & Outcomes',
        gate: false,
        tags: [],
        see: [
          'Placement Reports: 7 tabs (Overview → By Dept → By Batch → By Company → Offers → Unplaced Students → Referrals)',
          'Referral Impact page: alumni referrals funnel + top referrers',
          'Audit Trail: 12 action types (status updates, interviews, offers...)',
          'Outcome Evidence Center: 8 P0 metrics + 11 P1 placement metrics',
          'Export to CSV on all reports'
        ],
        do: [
          'Select a drive → view reports across 7 dimensions',
          'Filter referral impact by alumni, job, outcome (hired/offered/applied)',
          'Filter audit trail by action type',
          'View outcome evidence with date range filters',
          'Export any report to CSV for external use',
          'Year-over-year comparison: UI exists but not fully implemented'
        ],
        endAction: 'Full placement cycle documented — evidence ready for accreditation'
      },
      {
        num: 9,
        icon: '💬',
        title: 'Messaging',
        gate: false,
        tags: [],
        see: [
          'Messages icon in header (popover with unread count)',
          'Conversation list on left → chat window on right',
          'Real-time chat (messages appear instantly)',
          'Group chat creation option'
        ],
        do: [
          'Click message icon → open conversation',
          'Message students directly about placement opportunities',
          'Message alumni for referrals & mentorship coordination',
          'Message employers about drive coordination & interviews',
          'Create group chats for placement coordination'
        ],
        endAction: 'Communication flowing — students, alumni, employers all reachable'
      },
      {
        num: 10,
        icon: '🔔',
        title: 'Notifications',
        gate: false,
        tags: [],
        see: [
          'Notification bell in header (dropdown with recent alerts)',
          'Notifications page → defaults to "Placement" tab',
          'Placement-specific notifications: application status change → offer letter received → offer withdrawn → interview scheduled → interview feedback → placement bulk message',
          'Notification settings page: 8 categories with frequency (Account Security · Messages · Connections · Jobs & Applications · Mentorship · Events · Groups · Admin & System)',
          'Does NOT see connection requests (admin/employer feature)'
        ],
        do: [
          'Click bell → review placement notifications',
          'Open notifications page → switch to "Placement" tab',
          'Configure notification settings per category',
          'Set frequency: immediate / daily digest / weekly digest / off'
        ],
        endAction: 'Notifications configured — never miss a placement update'
      },
      {
        num: 11,
        icon: '📅',
        title: 'Events',
        gate: false,
        tags: [],
        see: [
          'Events list page: upcoming & past events',
          'Event cards: title, date, location, capacity, RSVP count',
          'Event detail page with tabs',
          '"My Registrations" page — events you\'ve registered for',
          'CANNOT create events (lacks events:create permission)',
          'CANNOT host events (employer/admin feature only)'
        ],
        do: [
          'Browse events → filter by date/type',
          'Click event → view details, see who\'s attending',
          'Register for events (job fairs, placement drives, workshops)',
          'Track your registrations in "My Registrations" page'
        ],
        endAction: 'Registered for relevant events — attending placement activities'
      },
      {
        num: 12,
        icon: '👥',
        title: 'Groups',
        gate: false,
        tags: [],
        see: [
          'Groups list page: all groups in your institution',
          'Group cards: name, member count, description',
          'Group detail page with posts & members'
        ],
        do: [
          'Browse groups → find placement-related groups',
          'Join groups to stay connected with students & alumni',
          'Manage groups you admin (if assigned as group admin)'
        ],
        endAction: 'Connected with placement community groups'
      },
      {
        num: 13,
        icon: '⚙️',
        title: 'Profile & Security Settings',
        gate: false,
        tags: [],
        see: [
          'Profile page: name, photo, headline, contact info',
          'Security page: password change, security question, active sessions, data export, account deletion',
          'Privacy Center: GDPR rights, data subject requests, consent preferences, sub-processors, retention policies'
        ],
        do: [
          'Update profile info → upload photo',
          'Change password → set security question',
          'Review active sessions → revoke if suspicious',
          'Export your data → manage consent',
          'Submit GDPR data subject request if needed'
        ],
        endAction: 'Account secured — privacy preferences set'
      },
      {
        num: 14,
        icon: '🆘',
        title: 'Help & Support',
        gate: false,
        tags: [],
        see: [
          'Help Center page: FAQs, guides, troubleshooting',
          'Role-specific help links: "How to manage placement drives" → placement page, "How to invite users" → users page, "How to view reports" → reports page',
          'Contact support via email',
          'CANNOT access platform support console (lacks platform.support.access)',
          'CANNOT report bugs via help center (admin-only)'
        ],
        do: [
          'Browse help articles → search for answers',
          'Click role-specific guide links for placement help',
          'Email support if articles don\'t solve the issue'
        ],
        endAction: 'Issue resolved — back to managing placements'
      }
    ]
  }
];
