/* role-data-platform.js
 * Role journey visualization data for 6 platform roles.
 * Defines window.ROLE_DATA_PLATFORM as an array of role objects.
 * Written in plain English — no route paths, no RPC names, no file names.
 */

window.ROLE_DATA_PLATFORM = [

  /* ───────────────────────────────────────────────
   * 1. PLATFORM_OWNER (Priority 10)
   * ─────────────────────────────────────────────── */
  {
    id: 'platform_owner',
    label: 'Platform Owner',
    subtitle: 'What a platform owner sees & does — 9 stages',
    verdict: {
      status: 'GO',
      readinessScore: 100,
      p0Count: 0,
      p1Count: 0,
      p1Issues: [],
      inspectedOn: '2026-08-05',
      inspector: 'Live Production UI/UX Inspection Playbook (9 phases + 6 UX categories)',
      evidencePacket: '.fados/runs/2026-08-03-ship-ready/role-6-platform-owner/EVIDENCE_PACKET.md',
      functionalResult: '10/10 routes accessible, 0 RPC errors, 0 network errors, 0 sidebar leaks',
      uxResult: 'Cat 1-6 ALL PASS — 1 contrast issue fixed (danger nav item error colors 3.68:1 → slate monochrome ~15:1) and re-verified. All Platform components monochromed (orange/amber/emerald/red/blue/green/violet/purple/indigo/teal/rose/yellow → slate).'
    },
    stages: [
      {
        num: 1,
        icon: '🔑',
        title: 'Receive Invitation',
        gate: false,
        tags: [],
        see: [
          'Email invitation from Platform Owner or system admin',
          'Pre-assigned "Platform Owner" role'
        ],
        do: [
          'Click invitation link → set password → account created',
          'Auto-redirect to platform dashboard (no onboarding, no approval)'
        ],
        endAction: 'Account active — land on platform dashboard'
      },
      {
        num: 2,
        icon: '📊',
        title: 'Platform Dashboard',
        gate: false,
        tags: [{ type: 'new', label: 'Expanded' }],
        see: [
          'KPI cards: Total Institutions, MRR, Active %, Churn Risk',
          'Package Distribution bar chart',
          'Quick Actions: Create New Tenant, Manage Packages, Invite User'
        ],
        do: [
          'Review KPI cards for platform-wide health',
          'Hover over chart bars to inspect package distribution',
          'Click a Quick Action to jump to the relevant tool'
        ],
        endAction: 'Platform overview absorbed — ready to manage'
      },
      {
        num: 3,
        icon: '🏛️',
        title: 'Manage Institutions',
        gate: false,
        tags: [],
        see: [
          'List of all tenant institutions with status indicators',
          'Create New Tenant button',
          'Per-tenant detail view with editable fields'
        ],
        do: [
          'Search or scroll the institution list',
          'Click "Create New Tenant" → fill details → save',
          'Open a tenant → view detail → edit fields → save'
        ],
        endAction: 'Institutions managed — list reflects changes'
      },
      {
        num: 4,
        icon: '📦',
        title: 'Manage Packages',
        gate: false,
        tags: [],
        see: [
          'Package management screen with all defined packages',
          'Feature Coverage view showing feature adoption across tenants'
        ],
        do: [
          'Create or edit a package and its feature set',
          'Open Feature Coverage to see which tenants use which features'
        ],
        endAction: 'Packages and feature coverage reviewed'
      },
      {
        num: 5,
        icon: '🎨',
        title: 'Template Studio',
        gate: false,
        tags: [{ type: 'new', label: 'Expanded' }],
        see: [
          'Template Studio with all available templates',
          'Template editor preview'
        ],
        do: [
          'Select a template to view or edit',
          'Modify template content → save changes'
        ],
        endAction: 'Templates updated — available to tenants'
      },
      {
        num: 6,
        icon: '🩺',
        title: 'Platform Health',
        gate: false,
        tags: [],
        see: [
          'Cross-tenant health metrics (healthy, warning, over limit, inactive)',
          'Per-tenant health summary table with health badges',
          'Bulk tenant operations: activate or suspend selected tenants',
          'Stat cards for platform-wide health counts'
        ],
        do: [
          'Review health metrics across all tenants',
          'Select tenants and apply bulk activate/suspend actions',
          'Identify tenants with warning or over-limit status'
        ],
        endAction: 'Platform health assessed — bulk actions taken if needed'
      },
      {
        num: 7,
        icon: '👥',
        title: 'Platform Users',
        gate: false,
        tags: [
          { type: 'missing', label: 'No Edit User Account' },
          { type: 'missing', label: 'No Deactivate' }
        ],
        see: [
          'List of all platform-level users and their roles',
          'Per-user tenant memberships with display names',
          'Assign Platform Role button (search by email)',
          'Add user to tenant or remove from tenant'
        ],
        do: [
          'Search for a user by email and assign a platform role',
          'Add a user as a member of a specific tenant',
          'Remove a user from a tenant (revokes tenant access)',
          'View user tenant memberships and roles'
        ],
        endAction: 'Platform users managed — roles and tenant memberships updated'
      },
      {
        num: 8,
        icon: '🛠️',
        title: 'Support, Security & Role Swap',
        gate: false,
        tags: [
          { type: 'new', label: 'Expanded' },
          { type: 'new', label: 'View-As Available' }
        ],
        see: [
          'Support Tickets queue — PO has platform.support.access',
          'Access Control panel — PO has platform.security.alert (manage security alerts)',
          'Role Swap option to switch between assigned roles — PO has platform.roleplay.swap',
          'View-As impersonation — PO receives ALL permissions from permission_catalog at runtime via get_my_permissions(), including platform.impersonation.start'
        ],
        do: [
          'Open Support Tickets queue → view and manage tenant support requests',
          'Open Access Control → manage security alerts',
          'Use Role Swap to switch to another assigned role',
          'Use View-As impersonation to view the platform as another user (PO has all permissions including platform.impersonation.start)'
        ],
        endAction: 'Support and security managed — role swapped or View-As used as needed.'
      },
      {
        num: 9,
        icon: '⚙️',
        title: 'Settings & Platform Config',
        gate: false,
        tags: [],
        see: [
          'Profile settings, security settings, notification settings, privacy center',
          'Platform settings management — SMTP, storage, feature flags (PO has platform.settings.manage)',
          'SMTP configuration (PO has platform.smtp.configure)',
          'Storage backup management (PO has platform.storage.backup)',
          'Notification bell in header — PO CAN view and dismiss notifications'
        ],
        do: [
          'Update profile details → save',
          'Review security and notification preferences',
          'Configure platform-wide SMTP settings',
          'Run platform storage backups',
          'Manage feature flags and platform-wide settings'
        ],
        endAction: 'Settings and platform config fully managed'
      }
    ]
  },

  /* ───────────────────────────────────────────────
   * 2. PLATFORM_ADMIN (Priority 20)
   * ─────────────────────────────────────────────── */
  {
    id: 'platform_admin',
    label: 'Platform Admin',
    subtitle: 'What a platform admin sees & does — 8 stages',
    verdict: {
      status: 'GO',
      readinessScore: 100,
      p0Count: 0,
      p1Count: 0,
      p1Issues: [],
      inspectedOn: '2026-08-05',
      inspector: 'Live Production UI/UX Inspection Playbook (9 phases + 6 UX categories) + Eagle View Audit (PA Deep Audit 2026-08-05)',
      evidencePacket: '.fados/runs/2026-08-03-ship-ready/role-5-platform-admin/EVIDENCE_PACKET.md',
      functionalResult: '10/10 routes accessible (added /platform/settings), 0 RPC errors, 0 network errors, 0 sidebar leaks (W5 fix extended to PA)',
      uxResult: 'Cat 1-6 ALL PASS — 6 contrast issues fixed (global --fc-text-muted and --app-body → slate-800, 6 Platform components text-gray/slate-500/700 → 800, colored badges → slate, text-slate-400 → 800, text-blue-600 → slate-800, active tab → slate) and re-verified. PA Deep Audit: 7 missing platform permissions added to frontend mock, /platform/settings route added (G16), W5 tenant leak fixed for PA.'
    },
    stages: [
      {
        num: 1,
        icon: '🔑',
        title: 'Receive Invitation',
        gate: false,
        tags: [],
        see: [
          'Email invitation from Platform Owner or system admin',
          'Pre-assigned "Platform Admin" role'
        ],
        do: [
          'Click invitation link → set password → account created',
          'Auto-redirect to platform dashboard (no onboarding, no approval)'
        ],
        endAction: 'Account active — land on platform dashboard'
      },
      {
        num: 2,
        icon: '📊',
        title: 'Platform Dashboard',
        gate: false,
        tags: [],
        see: [
          'KPI cards: Total Institutions, MRR, Active %, Churn Risk',
          'Package Distribution bar chart',
          'Quick Actions: Create New Tenant, Manage Packages, Invite User'
        ],
        do: [
          'Review KPI cards for platform-wide health',
          'Hover over chart bars to inspect package distribution',
          'Click a Quick Action to jump to the relevant tool'
        ],
        endAction: 'Platform overview absorbed — ready to manage'
      },
      {
        num: 3,
        icon: '🏛️',
        title: 'Manage Institutions',
        gate: false,
        tags: [],
        see: [
          'List of all tenant institutions with status indicators',
          'Create New Tenant button',
          'Per-tenant detail view with editable fields'
        ],
        do: [
          'Search or scroll the institution list',
          'Click "Create New Tenant" → fill details → save',
          'Open a tenant → view detail → edit fields → save'
        ],
        endAction: 'Institutions managed — list reflects changes'
      },
      {
        num: 4,
        icon: '📦',
        title: 'Manage Packages',
        gate: false,
        tags: [],
        see: [
          'Package management screen with all defined packages',
          'Feature Coverage view showing feature adoption across tenants'
        ],
        do: [
          'Create or edit a package and its feature set',
          'Open Feature Coverage to see which tenants use which features'
        ],
        endAction: 'Packages and feature coverage reviewed'
      },
      {
        num: 5,
        icon: '🎨',
        title: 'Template Studio',
        gate: false,
        tags: [],
        see: [
          'Template Studio with all available templates',
          'Template editor preview'
        ],
        do: [
          'Select a template to view or edit',
          'Modify template content → save changes'
        ],
        endAction: 'Templates updated — available to tenants'
      },
      {
        num: 6,
        icon: '🩺',
        title: 'Platform Health',
        gate: false,
        tags: [],
        see: [
          'Cross-tenant health metrics (healthy, warning, over limit, inactive)',
          'Per-tenant health summary table with health badges',
          'Bulk tenant operations: activate or suspend selected tenants',
          'Stat cards for platform-wide health counts'
        ],
        do: [
          'Review health metrics across all tenants',
          'Select tenants and apply bulk activate/suspend actions',
          'Identify tenants with warning or over-limit status'
        ],
        endAction: 'Platform health assessed — bulk actions taken if needed'
      },
      {
        num: 7,
        icon: '👥',
        title: 'Platform Users',
        gate: false,
        tags: [
          { type: 'info', label: 'Invite Only (No Edit/Deactivate)' }
        ],
        see: [
          'List of all platform-level users and their roles',
          'Per-user tenant memberships with display names',
          'Assign Platform Role button (search by email)',
          'Add user to tenant or remove from tenant',
          'Note: PA can invite and assign roles but cannot edit or deactivate user accounts (design decision — only PO can deactivate)'
        ],
        do: [
          'Search for a user by email and assign a platform role',
          'Add a user as a member of a specific tenant',
          'Remove a user from a tenant (revokes tenant access)',
          'View user tenant memberships and roles'
        ],
        endAction: 'Platform users managed — roles and tenant memberships updated'
      },
      {
        num: 8,
        icon: '⚙️',
        title: 'Settings, Security & Help',
        gate: false,
        tags: [
          { type: 'info', label: 'No View-As (By Design)' },
          { type: 'info', label: 'No Role Swap (By Design)' }
        ],
        see: [
          'Profile settings, security settings, notification settings, privacy center',
          'Access Control panel — manage security alerts (PA has platform.security.alert)',
          'Support Tickets queue — PA has platform.support.access',
          'Platform Settings page — SMTP, storage, feature flags (PA has platform.settings.manage, platform.smtp.configure, platform.storage.backup)',
          'CANNOT use View-As impersonation — missing platform.impersonation.start permission (by design — only PO and PS have View-As)',
          'CANNOT swap between roles — role swap not available (by design — only PO has platform.roleplay.swap)'
        ],
        do: [
          'Update profile details → save',
          'Review security and notification preferences',
          'Open Access Control to manage security alerts',
          'Open Support Tickets to view and manage tenant support requests',
          'Configure platform-wide settings (SMTP, storage, feature flags)'
        ],
        endAction: 'Settings configured — security, support, and platform config accessible'
      }
    ]
  },

  /* ───────────────────────────────────────────────
   * 3. IMPLEMENTATION_OFFICER (Priority 30)
   * ─────────────────────────────────────────────── */
  {
    id: 'implementation_officer',
    label: 'Implementation Officer',
    subtitle: 'What an implementation officer sees & does — 5 stages',
    verdict: {
      status: 'GO',
      readinessScore: 100,
      p0Count: 0,
      p1Count: 0,
      p1Issues: [],
      inspectedOn: '2026-08-05',
      inspector: 'Live Production UI/UX Inspection Playbook (9 phases + 6 UX categories) + Eagle View Audit (IO Deep Audit 2026-08-05)',
      evidencePacket: '.fados/runs/2026-08-03-ship-ready/role-4-implementation-officer/EVIDENCE_PACKET.md',
      functionalResult: '3/3 routes accessible, 0 RPC errors, 0 network errors, 0 sidebar leaks. Step Advance + Status Change now functional via RPCs.',
      uxResult: 'Cat 1-6 ALL PASS — 5 contrast issues fixed and re-verified. IO Deep Audit: advance_onboarding_step + update_onboarding_status RPCs added, frontend mock fixed (notifications.access + profile.settings.access added), G12 empty state verified (false positive).'
    },
    stages: [
      {
        num: 1,
        icon: '🔑',
        title: 'Receive Invitation',
        gate: false,
        tags: [],
        see: [
          'Email invitation from Platform Owner or system admin',
          'Pre-assigned "Implementation Officer" role'
        ],
        do: [
          'Click invitation link → set password → account created',
          'Auto-redirect to implementation dashboard (no onboarding, no approval)'
        ],
        endAction: 'Account active — land on implementation dashboard'
      },
      {
        num: 2,
        icon: '📋',
        title: 'Implementation Dashboard',
        gate: false,
        tags: [
          { type: 'new', label: 'Expanded' },
          { type: 'missing', label: 'No Create Institution' }
        ],
        see: [
          'KPI cards: Active Onboardings, Completed (30d), Failed/Abandoned, Total Sessions',
          'Recent Onboarding Sessions table with status filter',
          '"View Full Queue" link button',
          'Status filter dropdown (in progress, completed, failed, abandoned)',
          '"Implementation" badge in header'
        ],
        do: [
          'Review KPI cards for onboarding pipeline status',
          'Filter recent sessions by status',
          'Click "View Full Queue" to open the full onboarding queue',
          'Click a session row to open its case detail'
        ],
        endAction: 'Onboarding pipeline status understood — ready to work the queue'
      },
      {
        num: 3,
        icon: '🗂️',
        title: 'Onboarding Queue',
        gate: false,
        tags: [
          { type: 'missing', label: 'No Sort' },
          { type: 'missing', label: 'No Bulk Actions' }
        ],
        see: [
          'Full list of all onboarding sessions with institution, status, current step, and dates',
          'Filter by status (in progress, completed, failed, abandoned)',
          'Search by tenant name or current step',
          'Pagination with configurable page size (25, 50, 100)',
          'Refresh button',
          'Back-to-dashboard link'
        ],
        do: [
          'Filter sessions by status or search by tenant name/step',
          'Change page size for session volume',
          'Click a session row to open its case detail',
          'Click Refresh to reload the queue'
        ],
        endAction: 'Queue triaged — session selected for review'
      },
      {
        num: 4,
        icon: '🔍',
        title: 'Onboarding Case Detail',
        gate: false,
        tags: [
          { type: 'new', label: 'Step Advance' },
          { type: 'new', label: 'Status Change' }
        ],
        see: [
          'Session overview with progress bar and 7-step checklist (welcome → complete)',
          'Blocker alert with "Contact owner" (mailto) and "Escalate to queue" buttons',
          'Activity timeline (started, last advanced, completed, notes)',
          'Accountable Owner card with avatar, name, email, and mailto link',
          '6 quick action links: Institution Details, Branding Setup, Invite Users, Package Status, Support Access, Institution Settings',
          'Add note input with Enter-to-submit',
          'Advance to Next Step button (calls advance_onboarding_step RPC)',
          'Status change buttons: Mark Completed, Mark Failed, Abandon (calls update_onboarding_status RPC)'
        ],
        do: [
          'Review the 7-step progress tracker and identify stalled steps',
          'Add implementation notes to the activity timeline',
          'Contact the institution owner via email if blocked',
          'Escalate back to the queue if blocked',
          'Click action links to jump to institution config, branding, invites, package, or settings',
          'Advance the onboarding step when current step is complete',
          'Change session status: mark completed, failed, or abandoned'
        ],
        endAction: 'Case reviewed — steps advanced, status updated, notes added, owner contacted, or escalated'
      },
      {
        num: 5,
        icon: '⚙️',
        title: 'Settings & Help',
        gate: false,
        tags: [
          { type: 'missing', label: 'No Messaging' },
          { type: 'missing', label: 'No Support' }
        ],
        see: [
          'Notification bell in header — IO CAN view and dismiss notifications',
          'Profile, security, and notification settings accessible via user menu',
          'CANNOT send or receive direct messages — messaging not available for platform roles',
          'CANNOT access help center or create support tickets — support not available'
        ],
        do: [
          'Click notification bell to view recent notifications',
          'Open profile settings, security settings, or notification preferences from user menu',
          'Contact a platform admin directly for assistance (no in-platform support channel)'
        ],
        endAction: 'Notifications and settings available — messaging and support not available'
      }
    ]
  },

  /* ───────────────────────────────────────────────
   * 4. CUSTOMER_SUCCESS_MANAGER (Priority 35)
   * ─────────────────────────────────────────────── */
  {
    id: 'customer_success_manager',
    label: 'Customer Success Manager',
    subtitle: 'What a customer success manager sees & does — 7 stages',
    verdict: {
      status: 'GO',
      readinessScore: 100,
      p0Count: 0,
      p1Count: 0,
      p1Issues: [],
      inspectedOn: '2026-08-05',
      inspector: 'Live Production UI/UX Inspection Playbook (9 phases + 6 UX categories) + Eagle View Audit (CSM Deep Audit 2026-08-05)',
      evidencePacket: '.fados/runs/2026-08-03-ship-ready/role-3-customer-success-manager/EVIDENCE_PACKET.md',
      functionalResult: '5/5 routes accessible, 0 RPC errors, 0 network errors, 0 sidebar leaks. G14 error state verified (false positive). G11 empty state verified (false positive).',
      uxResult: 'Cat 1-6 ALL PASS — 5 contrast issues fixed and re-verified. CSM Deep Audit: 4 missing permissions added to frontend mock (notifications.access, profile.settings.access, platform.email.send, platform.email.send_templated). K4 RenewalsPipeline shared with AM is by design (permission split handles isolation).'
    },
    stages: [
      {
        num: 1,
        icon: '🔑',
        title: 'Receive Invitation',
        gate: false,
        tags: [],
        see: [
          'Email invitation from Platform Owner or system admin',
          'Pre-assigned "Customer Success Manager" role'
        ],
        do: [
          'Click invitation link → set password → account created',
          'Auto-redirect to customer success dashboard (no onboarding, no approval)'
        ],
        endAction: 'Account active — land on customer success dashboard'
      },
      {
        num: 2,
        icon: '📈',
        title: 'CSM Dashboard',
        gate: false,
        tags: [
          { type: 'new', label: 'Expanded' },
          { type: 'missing', label: 'No Tenant Detail View' }
        ],
        see: [
          'KPI cards: Active Institutions, Healthy (score ≥70), At-Risk (score <50), Upcoming Renewals (30d), Scheduled QBRs',
          'Quick Actions: Institution Health, Renewals, QBRs, Engagement',
          'Institution Overview table with search and status filter',
          '"CSM" badge in header'
        ],
        do: [
          'Review KPI cards for portfolio health',
          'Click a Quick Action to jump to the relevant tool',
          'Search or filter the institution overview table'
        ],
        endAction: 'Portfolio health understood — but cannot drill into individual tenant profiles'
      },
      {
        num: 3,
        icon: '❤️',
        title: 'Institution Health',
        gate: false,
        tags: [
          { type: 'missing', label: 'View-Only' },
          { type: 'missing', label: 'No Sort' },
          { type: 'missing', label: 'No Tenant Detail' }
        ],
        see: [
          'Health score cards per institution with color-coded indicators (green ≥70, amber 50-69, red <50)',
          'Filter by health tier: Healthy (≥70), Watch (50-69), At-Risk (<50)',
          'Search by tenant name',
          'Cross-module navigation pills to Renewals, QBRs, Engagement',
          'Institution status and calculated date per score'
        ],
        do: [
          'Review health scores across the portfolio',
          'Filter by health tier or search by tenant name',
          'View score and status for each institution'
        ],
        endAction: 'At-risk tenants identified — but cannot open tenant detail or edit scores'
      },
      {
        num: 4,
        icon: '🔄',
        title: 'Renewals Pipeline',
        gate: false,
        tags: [
          { type: 'missing', label: 'View-Only' },
          { type: 'missing', label: 'No Create' },
          { type: 'missing', label: 'No Edit' },
          { type: 'missing', label: 'Shared with AM' }
        ],
        see: [
          'Upcoming renewals list with dates, ARR, and status badges',
          'Status filter (upcoming, in review, renewed, churned, expired)',
          'Search by tenant name or notes',
          'Cross-module navigation pills to Health, QBRs, Engagement'
        ],
        do: [
          'Review renewals sorted by date',
          'Filter by status or search by tenant name',
          'View renewal notes and ARR values'
        ],
        endAction: 'Renewals pipeline reviewed — but cannot create, edit, or update status (shared AM component)'
      },
      {
        num: 5,
        icon: '📅',
        title: 'QBR Sessions',
        gate: false,
        tags: [
          { type: 'missing', label: 'View-Only' },
          { type: 'missing', label: 'No Schedule' },
          { type: 'missing', label: 'No Edit' }
        ],
        see: [
          'QBR session cards per institution with scheduled date, status, and action item count',
          'Summary card: Total Sessions, Upcoming (scheduled), Completed counts',
          'Status filter (scheduled, completed, cancelled, rescheduled)',
          'Search by tenant name or notes',
          'Cross-module navigation pills to Health, Renewals, Engagement'
        ],
        do: [
          'Review QBR sessions across the portfolio',
          'Filter by status or search by tenant name',
          'View action item counts and session notes'
        ],
        endAction: 'QBR sessions reviewed — but cannot schedule, edit, or update sessions'
      },
      {
        num: 6,
        icon: '�',
        title: 'Engagement Metrics',
        gate: false,
        tags: [
          { type: 'missing', label: 'View-Only' },
          { type: 'missing', label: 'No Export' },
          { type: 'missing', label: 'No Charts' }
        ],
        see: [
          'Engagement metric cards per institution with metric type, value, and recorded date',
          'Summary card: Total Active Users across all institutions',
          'Metric types: Active Users, Sessions, Feature Usage, API Calls',
          'Filter by metric type or search by tenant name',
          'Cross-module navigation pills to Health, Renewals, QBRs'
        ],
        do: [
          'Review engagement metrics across the portfolio',
          'Filter by metric type or search by tenant name',
          'View total active users summary'
        ],
        endAction: 'Engagement metrics reviewed — but cannot export, chart, or drill into trends'
      },
      {
        num: 7,
        icon: '⚙️',
        title: 'Settings & Help',
        gate: false,
        tags: [
          { type: 'missing', label: 'No Messaging' },
          { type: 'missing', label: 'No Support' }
        ],
        see: [
          'Notification bell in header — CSM CAN view and dismiss notifications',
          'Profile, security, and notification settings accessible via user menu',
          'CANNOT send or receive direct messages — messaging not available for platform roles',
          'CANNOT access help center or create support tickets — support not available'
        ],
        do: [
          'Click notification bell to view recent notifications',
          'Open profile settings, security settings, or notification preferences from user menu',
          'Contact a platform admin directly for assistance (no in-platform support channel)'
        ],
        endAction: 'Notifications and settings available — messaging and support not available'
      }
    ]
  },

  /* ───────────────────────────────────────────────
   * 5. PLATFORM_SUPPORT (Priority 36)
   * ─────────────────────────────────────────────── */
  {
    id: 'platform_support',
    label: 'Platform Support',
    subtitle: 'What a platform support agent sees & does — 5 stages',
    verdict: {
      status: 'GO',
      readinessScore: 100,
      p0Count: 0,
      p1Count: 0,
      p1Issues: [],
      inspectedOn: '2026-08-05',
      inspector: 'Live Production UI/UX Inspection Playbook (9 phases + 6 UX categories) + Eagle View Audit (PS Deep Audit 2026-08-05)',
      evidencePacket: '.fados/runs/2026-08-03-ship-ready/role-2-platform-support/EVIDENCE_PACKET.md',
      functionalResult: '2/2 routes accessible, 0 RPC errors, 0 network errors, 0 sidebar leaks. W7 verified: RPC failure handled gracefully.',
      uxResult: 'Cat 1-6 ALL PASS — 5 contrast issues fixed and re-verified. PS Deep Audit: 2 missing permissions added to frontend mock (notifications.access, profile.settings.access). View-As consent-based flow verified.'
    },
    stages: [
      {
        num: 1,
        icon: '🔑',
        title: 'Receive Invitation',
        gate: false,
        tags: [],
        see: [
          'Email invitation from Platform Owner or system admin',
          'Pre-assigned "Platform Support" role'
        ],
        do: [
          'Click invitation link → set password → account created',
          'Auto-redirect to support queue (no onboarding, no approval)'
        ],
        endAction: 'Account active — land on support queue'
      },
      {
        num: 2,
        icon: '🎫',
        title: 'Support Queue',
        gate: false,
        tags: [
          { type: 'new', label: 'Expanded' },
          { type: 'missing', label: 'No Sort' },
          { type: 'missing', label: 'No Bulk Actions' },
          { type: 'fixed', label: 'WCAG Contrast Fixed' }
        ],
        see: [
          'Bugs & Issues Tracker with all tickets across all tenants',
          'Filter by status (open, in progress, waiting user, resolved, closed, spam)',
          'Filter by severity (low, medium, high, critical)',
          'Search by ticket number or subject',
          'Pagination with configurable page size (25, 50, 100)',
          'Waiting count badge showing open + waiting-on-user tickets',
          'Refresh button with Ctrl+R keyboard shortcut'
        ],
        do: [
          'Filter tickets by status, severity, or search term',
          'Change page size for ticket volume',
          'Click a ticket row to open its detail view',
          'Press Ctrl+R to refresh the queue'
        ],
        endAction: 'Queue triaged — ticket selected for action'
      },
      {
        num: 3,
        icon: '📝',
        title: 'Ticket Detail',
        gate: false,
        tags: [],
        see: [
          'Individual ticket with full conversation history and attachments',
          'Status, severity, assignee, module, and diagnostics fields',
          'Public reply form with file attachment support',
          'Internal note form with file attachment support',
          'Status change form with reason requirement for resolved/closed/spam',
          'Assign/unassign ticket form'
        ],
        do: [
          'Read the ticket conversation, diagnostics, and context',
          'Reply publicly to the reporter with optional attachments',
          'Add internal notes (not visible to the reporter) with attachments',
          'Update ticket status (requires reason for resolved/closed/spam)',
          'Assign or unassign the ticket',
          'View image and file attachments in the conversation'
        ],
        endAction: 'Ticket handled — response sent, status updated, or note added'
      },
      {
        num: 4,
        icon: '👁️',
        title: 'View-As (Consent-Based)',
        gate: false,
        tags: [
          { type: 'new', label: 'Expanded' },
          { type: 'missing', label: 'Consent Required' },
          { type: 'missing', label: 'Read-Only' }
        ],
        see: [
          'Institution View-As page with "Request Tenant Access" button',
          'List of own access requests with status (pending, approved, denied, revoked, expired)',
          'Active access banner with countdown timer and "Start View-As" button',
          'Active view-as session banner with "Exit View-As" button',
          'Real-time updates when tenant admin approves/denies/revokes access'
        ],
        do: [
          'Click "Request Tenant Access" → select institution and provide reason',
          'Wait for tenant admin to approve (real-time notification on approval)',
          'Once approved, click "Start View-As" to view the institution as that role',
          'Reproduce the issue from the institution\'s perspective (read-only, no data export)',
          'Click "Exit View-As" to return to the support console',
          'Access auto-expires after the approved time window'
        ],
        endAction: 'Issue reproduced from institution\'s view — consent-based, time-limited, read-only'
      },
      {
        num: 5,
        icon: '⚙️',
        title: 'Settings & Help',
        gate: false,
        tags: [
          { type: 'missing', label: 'No Messaging' }
        ],
        see: [
          'Notification bell in header — PS CAN view and dismiss notifications',
          'Profile, security, and notification settings accessible via user menu',
          'CANNOT send or receive direct messages — messaging not available for platform roles',
          'Support tools ARE available — this role has platform.support.access'
        ],
        do: [
          'Click notification bell to view recent notifications',
          'Open profile settings, security settings, or notification preferences from user menu',
          'Use the support queue and view-as tools as needed'
        ],
        endAction: 'Notifications and settings available — messaging not available'
      }
    ]
  },

  /* ───────────────────────────────────────────────
   * 6. ACCOUNT_MANAGER (Priority 40)
   * ─────────────────────────────────────────────── */
  {
    id: 'account_manager',
    label: 'Account Manager',
    subtitle: 'What an account manager sees & does — 6 stages',
    verdict: {
      status: 'GO',
      readinessScore: 100,
      p0Count: 0,
      p1Count: 0,
      p1Issues: [],
      inspectedOn: '2026-08-05',
      inspector: 'Live Production UI/UX Inspection Playbook (9 phases + 6 UX categories) + Eagle View Audit (AM Deep Audit 2026-08-05)',
      evidencePacket: '.fados/runs/2026-08-03-ship-ready/role-1-account-manager/EVIDENCE_PACKET.md',
      functionalResult: '5/5 routes accessible, 0 RPC errors, 0 network errors, 0 sidebar leaks. G10 empty state verified (false positive).',
      uxResult: 'Cat 1-6 ALL PASS — contrast issue fixed and re-verified. AM Deep Audit: 6 missing permissions added to frontend mock (notifications.access, profile.settings.access, platform.email.send, platform.email.send_templated, platform.entitlements.manage, platform.packages.manage). All AM components have empty states and error states.'
    },
    stages: [
      {
        num: 1,
        icon: '🔑',
        title: 'Receive Invitation',
        gate: false,
        tags: [],
        see: [
          'Email invitation from Platform Owner or system admin',
          'Pre-assigned "Account Manager" role'
        ],
        do: [
          'Click invitation link → set password → account created',
          'Auto-redirect to account management dashboard (no onboarding, no approval)'
        ],
        endAction: 'Account active — land on account management dashboard'
      },
      {
        num: 2,
        icon: '💼',
        title: 'AM Dashboard',
        gate: false,
        tags: [
          { type: 'new', label: 'Expanded' },
          { type: 'verified', label: 'Currency Hardcoded $' },
          { type: 'verified', label: 'No Tenant Detail View' },
          { type: 'fixed', label: 'WCAG Contrast Fixed' }
        ],
        see: [
          'KPI cards: Total Accounts with ARR, Active Accounts, Renewals 30d, Expansion Ops',
          'Quick Actions: Renewals Pipeline, Expansion, Contracts, NRR Snapshots',
          'Account Overview table with tenant name, status, and customer-since date',
          'Search and status filter for accounts',
          '"Account Manager" badge in header'
        ],
        do: [
          'Review KPI cards for account portfolio status',
          'Click a Quick Action to jump to the relevant tool',
          'Search or filter the account overview table'
        ],
        endAction: 'Portfolio status understood — but cannot drill into individual tenant commercial profiles'
      },
      {
        num: 3,
        icon: '🔄',
        title: 'Renewals Pipeline',
        gate: false,
        tags: [
          { type: 'verified', label: 'View-Only' },
          { type: 'verified', label: 'No Create' },
          { type: 'verified', label: 'No Edit' },
          { type: 'verified', label: 'Expired Filter Missing' }
        ],
        see: [
          'Upcoming renewals list with dates, ARR, and status badges',
          'Status filter dropdown (upcoming, in review, renewed, churned)',
          'Search by tenant name or notes',
          'Cross-module navigation pills to other AM tools'
        ],
        do: [
          'Review renewals sorted by date',
          'Filter by status or search by tenant name',
          'View renewal notes and ARR values'
        ],
        endAction: 'Renewals pipeline reviewed — but cannot create, edit, or update status'
      },
      {
        num: 4,
        icon: '🚀',
        title: 'Expansion Opportunities',
        gate: false,
        tags: [
          { type: 'verified', label: 'View-Only' },
          { type: 'verified', label: 'No Create' },
          { type: 'verified', label: 'No Edit' }
        ],
        see: [
          'Upsell, cross-sell, addon, and tier upgrade opportunities per account',
          'Total pipeline value summary card',
          'Qualification status badges (identified, qualified, proposed, won, lost)',
          'Search and status filter controls'
        ],
        do: [
          'Review expansion opportunities across accounts',
          'Filter by status or search by tenant name',
          'View total pipeline value'
        ],
        endAction: 'Expansion pipeline reviewed — but cannot create or progress opportunities through stages'
      },
      {
        num: 5,
        icon: '📄',
        title: 'Contracts & NRR',
        gate: false,
        tags: [
          { type: 'verified', label: 'View-Only' },
          { type: 'verified', label: 'No Create' },
          { type: 'verified', label: 'No Edit' },
          { type: 'verified', label: 'No Export' }
        ],
        see: [
          'Contract list per account with start/end dates, ARR, and status badges',
          'Total contract ARR summary card',
          'NRR snapshots table with starting/ending ARR and NRR percentage',
          'Average NRR across all institutions with color-coded indicators'
        ],
        do: [
          'Review contracts sorted by end date',
          'Filter contracts by status or search by tenant name',
          'Review NRR snapshots to spot retention trends',
          'Filter NRR by period or search by tenant name'
        ],
        endAction: 'Contracts and NRR reviewed — but cannot create, edit, or export data'
      },
      {
        num: 6,
        icon: '⚙️',
        title: 'Settings & Help',
        gate: false,
        tags: [
          { type: 'verified', label: 'No Messaging' },
          { type: 'verified', label: 'No Support' }
        ],
        see: [
          'Notification bell in header — AM CAN view and dismiss notifications',
          'Profile, security, and notification settings accessible via user menu',
          'CANNOT send or receive direct messages — messaging not available for platform roles',
          'CANNOT access help center or create support tickets — support not available'
        ],
        do: [
          'Click notification bell to view recent notifications',
          'Open profile settings, security settings, or notification preferences from user menu',
          'Contact a platform admin directly for assistance (no in-platform support channel)'
        ],
        endAction: 'Notifications and settings available — messaging and support not available'
      }
    ]
  }

];
