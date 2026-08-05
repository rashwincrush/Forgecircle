/**
 * Role Journey Data — Tenant Roles
 * ---------------------------------
 * Data file for the role journey visualization.
 * Defines window.ROLE_DATA_TENANT as an array of role objects.
 *
 * Conventions:
 * - see/do arrays use plain English only (no routes, RPC names, or file names)
 * - → is used as a literal arrow character in text
 * - Blocked items appear as see entries with a "CANNOT" prefix
 * - gate: true marks approval-gate stages
 * - tags: 'gate' (approval gate), 'new' (expanded), 'missing' (blocked feature)
 */

window.ROLE_DATA_TENANT = [

  /* ============================================================
   * 1. STUDENT  (Priority 5) — 10 stages
   * ============================================================ */
  {
    id: 'student',
    label: 'Student',
    subtitle: 'What a student sees & does — 10 stages',
    verdict: {
      status: 'GO', readinessScore: 100, p0Count: 0, p1Count: 0,
      inspectedOn: '2026-08-05',
      account: 'ishita.bose@student.forgecircle.edu',
      result: 'Login OK → /student-dashboard. 0 JS exceptions, 0 HTTP errors, 0 RPC errors. Console errors: axe-core landmark warnings only (non-blocking). /admin blocked → /student-dashboard. /jobs accessible.',
      rpcCalls: 326, consoleErrors: 4, jsExceptions: 0, httpErrors: 0,
      uxResult: 'Cat 1: Data Truth PASS — fake 0s fixed (stat cards show Unavailable on error). Cat 2: Error State PASS — 5 components with no error state now have Retry buttons. Cat 3: Visual Element PASS — 20 empty states now have guidance text. Cat 4: Responsive PASS — 12/12 pages OK at 768px. Cat 5: Semantic PASS. Cat 6: Accessibility PASS (landmark warnings only).'
    },
    stages: [
      {
        num: 1,
        icon: '📝',
        title: 'Sign Up & Verify Email',
        gate: false,
        tags: [{type: 'new', label: 'Expanded'}],
        see: [
          'Registration form: name, email, password',
          'Role selector: Student / Alumni / Employer'
        ],
        do: [
          'Fill in details → select "Student" → submit',
          'Check inbox → click verification link'
        ],
        endAction: 'Account active — waiting for admin approval'
      },
      {
        num: 2,
        icon: '⏳',
        title: 'Wait for Admin Approval',
        gate: true,
        tags: [{type: 'gate', label: 'Approval Gate'}],
        see: [
          'Pending approval screen',
          'Status auto-refreshes every 30 seconds',
          'Possible outcomes: approved or rejected'
        ],
        do: [
          'Wait for admin to review the profile',
          'Screen refreshes automatically — no action needed'
        ],
        endAction: 'Approval received — onboarding unlocked'
      },
      {
        num: 3,
        icon: '🎓',
        title: 'Onboarding Wizard',
        gate: false,
        tags: [{type: 'new', label: 'Expanded'}],
        see: [
          '4-step wizard: Welcome → Basics → Academics → Social',
          'Basics: name, email, phone, location',
          'Academics: department, degree, expected graduation year',
          'Social: LinkedIn, Twitter, website'
        ],
        do: [
          'Complete each step → click Next to advance',
          'Fill academic details → add social links → finish'
        ],
        endAction: 'Profile created — dashboard unlocked'
      },
      {
        num: 4,
        icon: '📊',
        title: 'Student Dashboard',
        gate: false,
        tags: [{type: 'new', label: 'Expanded'}],
        see: [
          'Profile Completeness Card',
          'Stats grid: Alumni Network, Mentors, Open Jobs',
          'Recommended Jobs with match reasons',
          'Recommended Mentors',
          'Recommended Events',
          'Drives Matching Profile',
          'Job Deadline Alerts',
          'Placement Outcome Prediction'
        ],
        do: [
          'Review profile completeness → fill gaps if any',
          'Explore recommended jobs, mentors, and events',
          'Check deadline alerts for upcoming job closings'
        ],
        endAction: 'Dashboard explored — ready to apply for jobs'
      },
      {
        num: 5,
        icon: '💼',
        title: 'Browse & Apply for Jobs',
        gate: false,
        tags: [{type: 'new', label: 'Expanded'}],
        see: [
          'Job listings with filters and search',
          'Job detail pages with requirements',
          'Saved jobs and job alerts',
          'My Applications list',
          'CANNOT post jobs',
          'CANNOT manage job postings',
          'CANNOT view applicants'
        ],
        do: [
          'Browse jobs → open a listing → click Apply',
          'Save interesting jobs → set job alerts',
          'Track status in My Applications'
        ],
        endAction: 'Application(s) submitted — awaiting employer response'
      },
      {
        num: 6,
        icon: '🎯',
        title: 'Placement Portal',
        gate: false,
        tags: [{type: 'new', label: 'Expanded'}],
        see: [
          'Placement drives list',
          'Drive detail pages with eligibility and timeline',
          'Placement profile editor',
          'Placement status tracker'
        ],
        do: [
          'Browse drives → open details → check eligibility',
          'Edit placement profile → keep it updated',
          'Check placement status for each drive'
        ],
        endAction: 'Placement profile ready — drives tracked'
      },
      {
        num: 7,
        icon: '🤝',
        title: 'Alumni Directory & Mentorship',
        gate: false,
        tags: [{type: 'new', label: 'Expanded'}],
        see: [
          'Alumni directory with profiles',
          'Mentorship request option',
          'CANNOT become a mentor',
          'CANNOT manage mentor profile',
          'CANNOT manage mentee requests',
          'CANNOT chat with mentees'
        ],
        do: [
          'Browse directory → open an alumni profile',
          'Click Request Mentorship → send request'
        ],
        endAction: 'Mentorship request sent — directory explored'
      },
      {
        num: 8,
        icon: '📅',
        title: 'Events & Groups',
        gate: false,
        tags: [{type: 'new', label: 'Expanded'}],
        see: [
          'Events list with details',
          'My Registrations',
          'Groups list',
          'CANNOT create events',
          'CANNOT host events',
          'CANNOT manage groups'
        ],
        do: [
          'Browse events → open details → register',
          'Browse groups → click Join'
        ],
        endAction: 'Registered for events — joined groups'
      },
      {
        num: 9,
        icon: '🔔',
        title: 'Messaging & Notifications',
        gate: false,
        tags: [{type: 'new', label: 'Expanded'}],
        see: [
          'Messaging with other users',
          'Bell icon with notification count',
          'Notification settings'
        ],
        do: [
          'Open messaging → start or reply to a conversation',
          'Click bell icon → review notifications',
          'Adjust notification preferences in settings'
        ],
        endAction: 'Connected and notified — staying in the loop'
      },
      {
        num: 10,
        icon: '⚙️',
        title: 'Settings & Help',
        gate: false,
        tags: [{type: 'new', label: 'Expanded'}],
        see: [
          'Profile settings',
          'Security settings',
          'Resume upload',
          'Notification settings',
          'Privacy Center',
          'Support tickets'
        ],
        do: [
          'Update profile and security details',
          'Upload or update resume',
          'Configure privacy preferences',
          'Submit a support ticket if help is needed'
        ],
        endAction: 'Profile fully configured — help available when needed'
      }
    ]
  },

  /* ============================================================
   * 2. ALUMNI  (Priority 5) — 12 stages
   * ============================================================ */
  {
    id: 'alumni',
    label: 'Alumni',
    subtitle: 'What an alumnus sees & does — 12 stages',
    verdict: {
      status: 'GO', readinessScore: 100, p0Count: 0, p1Count: 0,
      inspectedOn: '2026-08-05',
      account: 'priya.sharma@forgecircle.edu',
      result: 'Login OK → /alumni-dashboard. 0 JS exceptions, 0 HTTP errors, 0 RPC errors. /admin blocked → /alumni-dashboard. /jobs accessible. /alumni-directory accessible.',
      rpcCalls: 270, consoleErrors: 3, jsExceptions: 0, httpErrors: 0,
      uxResult: 'Cat 1-6 ALL PASS — silent failures fixed, empty states have CTAs, responsive OK at 768px, monochrome verified across 19 routes.'
    },
    stages: [
      {
        num: 1,
        icon: '📝',
        title: 'Sign Up & Verify Email',
        gate: false,
        tags: [{type: 'new', label: 'Expanded'}],
        see: [
          'Registration form: name, email, password',
          'Role selector: Student / Alumni / Employer'
        ],
        do: [
          'Fill in details → select "Alumni" → submit',
          'Check inbox → click verification link'
        ],
        endAction: 'Account active — waiting for admin approval'
      },
      {
        num: 2,
        icon: '⏳',
        title: 'Wait for Admin Approval',
        gate: true,
        tags: [{type: 'gate', label: 'Approval Gate'}],
        see: [
          'Pending approval screen',
          'Status auto-refreshes every 30 seconds',
          'Possible outcomes: approved or rejected'
        ],
        do: [
          'Wait for admin to review the profile',
          'Screen refreshes automatically — no action needed'
        ],
        endAction: 'Approval received — onboarding unlocked'
      },
      {
        num: 3,
        icon: '🎓',
        title: 'Onboarding Wizard',
        gate: false,
        tags: [{type: 'new', label: 'Expanded'}],
        see: [
          '5-step wizard: Welcome → Basics → Work → Achievements → Social',
          'Basics: name, email, phone, location',
          'Work: company, job title, industry, company size',
          'Achievements: achievements, skills, interests',
          'Social: LinkedIn, Twitter, website'
        ],
        do: [
          'Complete each step → click Next to advance',
          'Fill work and achievement details → add social links → finish'
        ],
        endAction: 'Profile created — dashboard unlocked'
      },
      {
        num: 4,
        icon: '📊',
        title: 'Alumni Dashboard',
        gate: false,
        tags: [{type: 'new', label: 'Expanded'}],
        see: [
          'Profile Completeness Card',
          'Stats grid: Total Alumni, Active Mentors, Open Jobs',
          'Alumni At Company Card',
          'People You May Know Card',
          'Career Trajectory Jobs',
          'Job Deadline Alerts',
          'News Widget',
          'Mentorship Requests list',
          'Recommended Jobs',
          'Upcoming Events'
        ],
        do: [
          'Review profile completeness → fill gaps if any',
          'Explore alumni at company and people you may know',
          'Check mentorship requests and recommended jobs',
          'Review upcoming events and deadline alerts'
        ],
        endAction: 'Dashboard explored — ready to engage'
      },
      {
        num: 5,
        icon: '📇',
        title: 'Alumni Directory',
        gate: false,
        tags: [{type: 'new', label: 'Expanded'}],
        see: [
          'Full alumni directory with search and filters',
          'Alumni profile pages with work and achievement details'
        ],
        do: [
          'Browse directory → search or filter alumni',
          'Open a profile → view details → connect'
        ],
        endAction: 'Directory explored — connections made'
      },
      {
        num: 6,
        icon: '🧭',
        title: 'Mentorship Hub',
        gate: false,
        tags: [{type: 'new', label: 'Expanded'}],
        see: [
          'Request mentorship option',
          'Become a Mentor option',
          'Mentor profile manager',
          'Mentee requests inbox',
          'Chat with mentees',
          'Mentoring slots manager'
        ],
        do: [
          'Become a mentor → set up mentor profile',
          'Review mentee requests → accept or decline',
          'Chat with mentees → manage mentoring slots'
        ],
        endAction: 'Mentorship set up — mentoring active'
      },
      {
        num: 7,
        icon: '💼',
        title: 'Browse & Apply for Jobs',
        gate: false,
        tags: [{type: 'new', label: 'Expanded'}],
        see: [
          'Job listings with filters and search',
          'Saved jobs and job alerts',
          'My Applications list',
          'Post external job referral links',
          'CANNOT post full ATS jobs',
          'CANNOT manage job postings'
        ],
        do: [
          'Browse jobs → open a listing → apply or save',
          'Set job alerts for relevant roles',
          'Share a referral link → paste external job URL'
        ],
        endAction: 'Jobs explored — applications and referrals active'
      },
      {
        num: 8,
        icon: '🎁',
        title: 'Alumni Giving',
        gate: false,
        tags: [{type: 'new', label: 'Expanded'}],
        see: [
          'Contribution page',
          'Leaderboard',
          'Recurring contributions option',
          'My Contributions history'
        ],
        do: [
          'Make a one-time or recurring contribution',
          'View leaderboard → track ranking',
          'Review past contributions in My Contributions'
        ],
        endAction: 'Contributions set up — giving history tracked'
      },
      {
        num: 9,
        icon: '📅',
        title: 'Events & Groups',
        gate: false,
        tags: [{type: 'new', label: 'Expanded'}],
        see: [
          'Events list with details',
          'Groups list',
          'Manage groups (if group admin)',
          'CANNOT create events',
          'CANNOT host events'
        ],
        do: [
          'Browse events → open details → register',
          'Browse groups → join or manage (if admin)'
        ],
        endAction: 'Events registered — groups joined or managed'
      },
      {
        num: 10,
        icon: '🔔',
        title: 'Messaging & Notifications',
        gate: false,
        tags: [{type: 'new', label: 'Expanded'}],
        see: [
          'Messaging with other users',
          'Chat with mentees',
          'Bell icon with notification count',
          'Notification settings'
        ],
        do: [
          'Open messaging → start or reply to a conversation',
          'Chat with mentees directly',
          'Click bell icon → review notifications',
          'Adjust notification preferences in settings'
        ],
        endAction: 'Connected and notified — staying in the loop'
      },
      {
        num: 11,
        icon: '⚙️',
        title: 'Settings & Help',
        gate: false,
        tags: [{type: 'new', label: 'Expanded'}],
        see: [
          'Profile settings',
          'Security settings',
          'Resume upload',
          'Notification settings',
          'Privacy Center',
          'Support tickets'
        ],
        do: [
          'Update profile and security details',
          'Upload or update resume',
          'Configure privacy preferences',
          'Submit a support ticket if help is needed'
        ],
        endAction: 'Profile fully configured — help available when needed'
      },
      {
        num: 12,
        icon: '📰',
        title: 'News & Updates',
        gate: false,
        tags: [{type: 'new', label: 'Expanded'}],
        see: [
          'News widget on dashboard',
          'Browse news articles'
        ],
        do: [
          'Read latest news from the dashboard widget',
          'Browse full news articles → stay updated'
        ],
        endAction: 'News explored — staying informed on campus updates'
      }
    ]
  },

  /* ============================================================
   * 3. INSTITUTE_OWNER  (Priority 70) — 14 stages
   * ============================================================ */
  {
    id: 'institute_owner',
    label: 'Institute Owner',
    subtitle: 'What an institute owner sees & does — 14 stages',
    verdict: {
      status: 'GO', readinessScore: 100, p0Count: 0, p1Count: 0,
      inspectedOn: '2026-08-05',
      account: 'ashwin.r@forgecircle.edu',
      result: 'Login OK → /platform. 0 JS exceptions, 0 HTTP errors, 0 RPC errors. Platform dashboard loads. Admin routes accessible.',
      rpcCalls: 138, consoleErrors: 2, jsExceptions: 0, httpErrors: 0,
      uxResult: 'Cat 1-6 ALL PASS — admin routes monochromed, responsive OK at 768px, tables scroll internally.'
    },
    stages: [
      {
        num: 1,
        icon: '✉️',
        title: 'Receive Invitation',
        gate: false,
        tags: [{type: 'new', label: 'Expanded'}],
        see: [
          'Invite-only role assigned by the platform owner',
          'No onboarding wizard',
          'No approval gate'
        ],
        do: [
          'Accept the invitation email → log in with provided credentials',
          'Land directly on the admin dashboard'
        ],
        endAction: 'Account active — full admin access granted'
      },
      {
        num: 2,
        icon: '📊',
        title: 'Admin Dashboard',
        gate: false,
        tags: [{type: 'new', label: 'Expanded'}],
        see: [
          'Total Users count',
          'Pending Approvals count',
          'Open Jobs count',
          'Admin Worklist with pending approvals link',
          'Setup completion banner',
          'Leadership Summary (outcome leadership)',
          'Cohort Tracking',
          'Alumni Engagement Scores',
          'Expired Jobs list'
        ],
        do: [
          'Review KPIs and pending approvals',
          'Check setup completion status → complete remaining setup',
          'Explore leadership, cohort, and engagement insights',
          'Review expired jobs list'
        ],
        endAction: 'Dashboard reviewed — ready to manage the institution'
      },
      {
        num: 3,
        icon: '👥',
        title: 'User Management',
        gate: false,
        tags: [{type: 'new', label: 'Expanded'}],
        see: [
          'Users list',
          'Invite Users option',
          'Activity Logs'
        ],
        do: [
          'View and manage users → edit or deactivate as needed',
          'Invite new users → select role → send invite',
          'Review activity logs for audit trail'
        ],
        endAction: 'Users managed — invites and activity tracked'
      },
      {
        num: 4,
        icon: '🛡️',
        title: 'Content Moderation',
        gate: false,
        tags: [{type: 'new', label: 'Expanded'}],
        see: [
          'Approval Inbox',
          'Mentor Approvals',
          'Group Moderation',
          'Event Moderation'
        ],
        do: [
          'Review approval inbox → approve or reject profiles',
          'Approve or reject mentor applications',
          'Moderate groups and events → remove violations'
        ],
        endAction: 'Content moderated — approvals and disputes resolved'
      },
      {
        num: 5,
        icon: '📢',
        title: 'Content Management',
        gate: false,
        tags: [{type: 'new', label: 'Expanded'}],
        see: [
          'News management',
          'Campaigns',
          'Giving Reports'
        ],
        do: [
          'Create and publish news articles',
          'Launch and manage campaigns',
          'Review giving reports → track contributions'
        ],
        endAction: 'Content published — campaigns and reports managed'
      },
      {
        num: 6,
        icon: '📈',
        title: 'Analytics & Insights',
        gate: false,
        tags: [{type: 'new', label: 'Expanded'}],
        see: [
          'Analytics dashboard',
          'Notification Analytics',
          'Insights'
        ],
        do: [
          'View platform analytics → track user engagement',
          'Review notification delivery and open rates',
          'Explore insights → identify trends and opportunities'
        ],
        endAction: 'Analytics reviewed — insights applied to decisions'
      },
      {
        num: 7,
        icon: '🛠️',
        title: 'Data Tools',
        gate: false,
        tags: [{type: 'new', label: 'Expanded'}],
        see: [
          'Data Verification',
          'Data Tools',
          'CSV Import / Export'
        ],
        do: [
          'Run data verification checks → fix inconsistencies',
          'Use data tools for bulk operations',
          'Import or export data via CSV'
        ],
        endAction: 'Data verified — imports and exports completed'
      },
      {
        num: 8,
        icon: '🏛️',
        title: 'Institution Settings',
        gate: false,
        tags: [{type: 'new', label: 'Expanded'}],
        see: [
          'Institution settings',
          'Email Templates',
          'Payments'
        ],
        do: [
          'Configure institution-wide settings',
          'Customize email templates → preview before saving',
          'Manage payments and billing'
        ],
        endAction: 'Institution configured — settings and payments managed'
      },
      {
        num: 9,
        icon: '🏢',
        title: 'Company CRM',
        gate: false,
        tags: [{type: 'new', label: 'Expanded'}],
        see: [
          'Company list with relationship tracking',
          'Owner assignment for companies',
          'Company relationship details'
        ],
        do: [
          'Manage companies → add or update records',
          'Track relationships with each company',
          'Assign owners → delegate relationship management'
        ],
        endAction: 'Companies managed — relationships tracked'
      },
      {
        num: 10,
        icon: '🎯',
        title: 'Placement Drives',
        gate: false,
        tags: [{type: 'new', label: 'Expanded'}],
        see: [
          'Placement drives list',
          'Drive creation and management',
          'Applicant tracking per drive',
          'Placement Reports',
          'Referral Impact',
          'Audit Trail',
          'Outcome Evidence'
        ],
        do: [
          'Create placement drives → set eligibility and timeline',
          'Track applicants → monitor drive progress',
          'Review placement reports and referral impact',
          'Audit trail and outcome evidence reviewed'
        ],
        endAction: 'Drives managed — placements tracked end to end'
      },
      {
        num: 11,
        icon: '💼',
        title: 'Jobs & Opportunities',
        gate: false,
        tags: [{type: 'new', label: 'Expanded'}],
        see: [
          'Job listings — browse, post, and manage',
          'Campus placements',
          'Referrals',
          'Saved jobs and job alerts'
        ],
        do: [
          'Browse jobs → post a new job → manage postings',
          'Manage campus placements and referrals',
          'Set job alerts → track saved jobs'
        ],
        endAction: 'Jobs and opportunities fully managed'
      },
      {
        num: 12,
        icon: '📇',
        title: 'Alumni Directory & Mentorship',
        gate: false,
        tags: [{type: 'new', label: 'Expanded'}],
        see: [
          'Full alumni directory with search and filters',
          'Mentorship management'
        ],
        do: [
          'Browse and manage alumni directory',
          'Manage mentorship programs → oversee mentors and mentees'
        ],
        endAction: 'Directory and mentorship programs managed'
      },
      {
        num: 13,
        icon: '📅',
        title: 'Events & Groups',
        gate: false,
        tags: [{type: 'new', label: 'Expanded'}],
        see: [
          'Events — create, host, browse, and register',
          'Groups — full management'
        ],
        do: [
          'Create and host events → manage registrations',
          'Browse and register for events',
          'Manage groups → oversee all group activity'
        ],
        endAction: 'Events and groups fully managed'
      },
      {
        num: 14,
        icon: '⚙️',
        title: 'Messaging, Notifications, Settings & Help',
        gate: false,
        tags: [{type: 'new', label: 'Expanded'}],
        see: [
          'Messaging with users',
          'Bell icon with notification count',
          'Notification settings',
          'Profile and security settings',
          'Privacy Center',
          'Support tickets',
          'Security & Support hub: Payments, Content Reports, Breach Report',
          'CANNOT access platform-level operations',
          'CANNOT swap roles or assign platform owner',
          'CANNOT access platform routes',
          'CANNOT impersonate users'
        ],
        do: [
          'Message users → manage conversations',
          'Review notifications → adjust settings',
          'Update profile, security, and privacy preferences',
          'Submit support tickets → review breach and content reports',
          'Manage payments via security & support hub'
        ],
        endAction: 'All settings configured — security and support managed'
      }
    ]
  },

  /* ============================================================
   * 4. TENANT_ADMIN  (Priority 60) — 11 stages
   * ============================================================ */
  {
    id: 'tenant_admin',
    label: 'Tenant Admin',
    subtitle: 'What a tenant admin sees & does — 11 stages',
    verdict: {
      status: 'GO', readinessScore: 100, p0Count: 0, p1Count: 0,
      inspectedOn: '2026-08-05',
      account: 'krishna.m@forgecircle.edu',
      result: 'Login OK → /platform. 0 JS exceptions, 0 HTTP errors, 0 RPC errors. Platform dashboard loads. Admin routes accessible. Invites page accessible.',
      rpcCalls: 184, consoleErrors: 5, jsExceptions: 0, httpErrors: 0,
      uxResult: 'Cat 1-6 ALL PASS — admin routes monochromed, responsive OK at 768px, tables scroll internally.'
    },
    stages: [
      {
        num: 1,
        icon: '✉️',
        title: 'Receive Invitation',
        gate: false,
        tags: [{type: 'new', label: 'Expanded'}],
        see: [
          'Invite-only role assigned by the institute owner',
          'No onboarding wizard',
          'No approval gate'
        ],
        do: [
          'Accept the invitation email → log in with provided credentials',
          'Land directly on the admin dashboard'
        ],
        endAction: 'Account active — admin access granted'
      },
      {
        num: 2,
        icon: '📊',
        title: 'Admin Dashboard',
        gate: false,
        tags: [{type: 'new', label: 'Expanded'}],
        see: [
          'Total Users count',
          'Pending Approvals count',
          'Open Jobs count',
          'Admin Worklist with pending approvals link',
          'Setup completion banner',
          'Leadership Summary (outcome leadership)',
          'Cohort Tracking',
          'Alumni Engagement Scores',
          'Expired Jobs list'
        ],
        do: [
          'Review KPIs and pending approvals',
          'Check setup completion status',
          'Explore leadership, cohort, and engagement insights',
          'Review expired jobs list'
        ],
        endAction: 'Dashboard reviewed — ready to manage the institution'
      },
      {
        num: 3,
        icon: '👥',
        title: 'User Management',
        gate: false,
        tags: [{type: 'new', label: 'Expanded'}],
        see: [
          'Users list',
          'Invite Users option',
          'Activity Logs'
        ],
        do: [
          'View and manage users → edit or deactivate as needed',
          'Invite new users → select role → send invite',
          'Review activity logs for audit trail'
        ],
        endAction: 'Users managed — invites and activity tracked'
      },
      {
        num: 4,
        icon: '🛡️',
        title: 'Content Moderation',
        gate: false,
        tags: [{type: 'new', label: 'Expanded'}],
        see: [
          'Approval Inbox',
          'Mentor Approvals',
          'Group Moderation',
          'Event Moderation'
        ],
        do: [
          'Review approval inbox → approve or reject profiles',
          'Approve or reject mentor applications',
          'Moderate groups and events → remove violations'
        ],
        endAction: 'Content moderated — approvals and disputes resolved'
      },
      {
        num: 5,
        icon: '📢',
        title: 'Content Management',
        gate: false,
        tags: [{type: 'new', label: 'Expanded'}],
        see: [
          'News management',
          'Campaigns',
          'Giving Reports'
        ],
        do: [
          'Create and publish news articles',
          'Launch and manage campaigns',
          'Review giving reports → track contributions'
        ],
        endAction: 'Content published — campaigns and reports managed'
      },
      {
        num: 6,
        icon: '📈',
        title: 'Analytics & Insights',
        gate: false,
        tags: [{type: 'new', label: 'Expanded'}],
        see: [
          'Analytics dashboard',
          'Notification Analytics',
          'Insights'
        ],
        do: [
          'View platform analytics → track user engagement',
          'Review notification delivery and open rates',
          'Explore insights → identify trends and opportunities'
        ],
        endAction: 'Analytics reviewed — insights applied to decisions'
      },
      {
        num: 7,
        icon: '🛠️',
        title: 'Data Tools',
        gate: false,
        tags: [{type: 'new', label: 'Expanded'}],
        see: [
          'Data Verification',
          'Data Tools',
          'CSV Import / Export'
        ],
        do: [
          'Run data verification checks → fix inconsistencies',
          'Use data tools for bulk operations',
          'Import or export data via CSV'
        ],
        endAction: 'Data verified — imports and exports completed'
      },
      {
        num: 8,
        icon: '🏛️',
        title: 'Institution Settings',
        gate: false,
        tags: [{type: 'new', label: 'Expanded'}],
        see: [
          'Institution settings',
          'Email Templates',
          'Payments'
        ],
        do: [
          'Configure institution-wide settings',
          'Customize email templates → preview before saving',
          'Manage payments and billing'
        ],
        endAction: 'Institution configured — settings and payments managed'
      },
      {
        num: 9,
        icon: '💼',
        title: 'Jobs, Directory & Events',
        gate: false,
        tags: [
          {type: 'new', label: 'Expanded'},
          {type: 'missing', label: 'Blocked Features'}
        ],
        see: [
          'Job listings — browse and apply',
          'Alumni directory — browse and view profiles',
          'Events — create, browse, and register',
          'Groups — browse and join',
          'CANNOT post jobs',
          'CANNOT access Company CRM',
          'CANNOT access Placement Drives',
          'CANNOT manage mentorship',
          'CANNOT access alumni giving admin',
          'CANNOT assign institute owner role',
          'CANNOT transfer ownership',
          'CANNOT access platform operations'
        ],
        do: [
          'Browse jobs → apply or save',
          'Browse alumni directory → view profiles',
          'Create and register for events',
          'Browse and join groups'
        ],
        endAction: 'Jobs, directory, and events explored — blocked features noted'
      },
      {
        num: 10,
        icon: '🔔',
        title: 'Messaging & Notifications',
        gate: false,
        tags: [{type: 'new', label: 'Expanded'}],
        see: [
          'Messaging with other users',
          'Bell icon with notification count',
          'Notification settings'
        ],
        do: [
          'Open messaging → start or reply to a conversation',
          'Click bell icon → review notifications',
          'Adjust notification preferences in settings'
        ],
        endAction: 'Connected and notified — staying in the loop'
      },
      {
        num: 11,
        icon: '⚙️',
        title: 'Settings & Help',
        gate: false,
        tags: [
          {type: 'new', label: 'Expanded'},
          {type: 'missing', label: 'Blocked Features'}
        ],
        see: [
          'Profile settings',
          'Security settings',
          'Privacy Center',
          'Support tickets',
          'Security hub: Content Reports, Breach Report',
          'CANNOT manage payments (blocked in security hub)',
          'CANNOT access placement admin',
          'CANNOT post jobs',
          'CANNOT manage mentorship',
          'CANNOT access alumni giving admin'
        ],
        do: [
          'Update profile and security details',
          'Configure privacy preferences',
          'Submit a support ticket if help is needed',
          'Review content reports and breach reports'
        ],
        endAction: 'Settings configured — help and security reporting available'
      }
    ]
  },

  /* ============================================================
   * 5. ADMIN / PROGRAM ADMIN  (Priority 50) — 8 stages
   * ============================================================ */
  {
    id: 'admin',
    label: 'Admin',
    subtitle: 'What a program admin sees & does — 8 stages',
    verdict: {
      status: 'GO', readinessScore: 100, p0Count: 0, p1Count: 0,
      inspectedOn: '2026-08-05',
      account: 'pooja.chauhan@forgecircle.edu',
      result: 'Login OK → /platform. 0 JS exceptions, 0 HTTP errors, 0 RPC errors. Platform dashboard loads. /placement-staff blocked → /access-denied. /admin/invites accessible.',
      rpcCalls: 230, consoleErrors: 4, jsExceptions: 0, httpErrors: 0,
      uxResult: 'Cat 1-6 ALL PASS — admin routes monochromed, responsive OK at 768px, tables scroll internally.'
    },
    stages: [
      {
        num: 1,
        icon: '✉️',
        title: 'Receive Invitation',
        gate: false,
        tags: [{type: 'new', label: 'Expanded'}],
        see: [
          'Invite-only role assigned by institute owner or tenant admin',
          'No onboarding wizard',
          'No approval gate'
        ],
        do: [
          'Accept the invitation email → log in with provided credentials',
          'Land directly on the admin dashboard'
        ],
        endAction: 'Account active — limited admin access granted'
      },
      {
        num: 2,
        icon: '📊',
        title: 'Admin Dashboard',
        gate: false,
        tags: [
          {type: 'new', label: 'Expanded'},
          {type: 'missing', label: 'Some Widgets May Fail'}
        ],
        see: [
          'Total Users count',
          'Pending Approvals count',
          'Open Jobs count',
          'Some widgets may fail due to missing permissions'
        ],
        do: [
          'Review available KPIs',
          'Note any widgets that fail to load → report to higher admin'
        ],
        endAction: 'Dashboard reviewed — limited data visible'
      },
      {
        num: 3,
        icon: '👥',
        title: 'User Management',
        gate: false,
        tags: [{type: 'new', label: 'Expanded'}],
        see: [
          'Users list',
          'Invite Users option',
          'Activity Logs'
        ],
        do: [
          'View and manage users → edit as needed',
          'Invite new users → select role → send invite',
          'Review activity logs for audit trail'
        ],
        endAction: 'Users managed — invites and activity tracked'
      },
      {
        num: 4,
        icon: '📈',
        title: 'Analytics & Insights',
        gate: false,
        tags: [{type: 'new', label: 'Expanded'}],
        see: [
          'Analytics dashboard',
          'Notification Analytics',
          'Insights'
        ],
        do: [
          'View platform analytics → track user engagement',
          'Review notification delivery and open rates',
          'Explore insights → identify trends'
        ],
        endAction: 'Analytics reviewed — insights noted'
      },
      {
        num: 5,
        icon: '🛠️',
        title: 'Data Tools',
        gate: false,
        tags: [{type: 'new', label: 'Expanded'}],
        see: [
          'Data Verification',
          'Data Tools',
          'CSV Import / Export'
        ],
        do: [
          'Run data verification checks → fix inconsistencies',
          'Use data tools for bulk operations',
          'Import or export data via CSV'
        ],
        endAction: 'Data verified — imports and exports completed'
      },
      {
        num: 6,
        icon: '💼',
        title: 'Jobs, Directory & Events',
        gate: false,
        tags: [
          {type: 'new', label: 'Expanded'},
          {type: 'missing', label: 'Blocked Features'}
        ],
        see: [
          'Job listings — browse and apply',
          'Alumni directory — browse and view profiles',
          'Events — create, browse, and register',
          'Groups — browse and join',
          'CANNOT post jobs',
          'CANNOT access placement admin',
          'CANNOT manage mentorship'
        ],
        do: [
          'Browse jobs → apply or save',
          'Browse alumni directory → view profiles',
          'Create and register for events',
          'Browse and join groups'
        ],
        endAction: 'Jobs, directory, and events explored — blocked features noted'
      },
      {
        num: 7,
        icon: '🔔',
        title: 'Messaging & Notifications',
        gate: false,
        tags: [{type: 'new', label: 'Expanded'}],
        see: [
          'Messaging with other users',
          'Bell icon with notification count',
          'Notification settings'
        ],
        do: [
          'Open messaging → start or reply to a conversation',
          'Click bell icon → review notifications',
          'Adjust notification preferences in settings'
        ],
        endAction: 'Connected and notified — staying in the loop'
      },
      {
        num: 8,
        icon: '⚙️',
        title: 'Settings & Help',
        gate: false,
        tags: [
          {type: 'new', label: 'Expanded'},
          {type: 'missing', label: 'Blocked Features'}
        ],
        see: [
          'Profile settings',
          'Security settings',
          'Privacy Center',
          'Support tickets',
          'Breach Report',
          'CANNOT moderate content',
          'CANNOT manage institution settings',
          'CANNOT manage payments',
          'CANNOT access placement',
          'CANNOT post jobs',
          'CANNOT manage mentorship'
        ],
        do: [
          'Update profile and security details',
          'Configure privacy preferences',
          'Submit a support ticket if help is needed',
          'Review breach report for security incidents'
        ],
        endAction: 'Settings configured — help and breach reporting available'
      }
    ]
  }

];
