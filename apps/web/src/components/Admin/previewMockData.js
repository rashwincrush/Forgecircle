/**
 * TEMP PREVIEW: Mock data for public preview routes.
 * Remove these routes before production.
 */

export const mockFeatureCatalog = [
  {
    feature_key: 'directory_enabled',
    module: 'directory',
    display_name: 'Alumni Directory',
    description: 'Browse and search alumni profiles.',
    readiness_status: 'ready',
    routes: ['/directory', '/profile/:id'],
    feature_dependencies: [],
    feature_role_permissions: [
      { role: 'alumni', permission_key: 'view:directory' },
    ],
    backend_bindings: {
      tables: ['profiles', 'profile_visibility_settings'],
      rpcs: ['search_profiles'],
      rls_verified: true,
    },
    source_manifest_path: 'src/features/directory/manifest.json',
  },
  {
    feature_key: 'jobs_enabled',
    module: 'jobs',
    display_name: 'Job Board',
    description: 'Post and apply to jobs.',
    readiness_status: 'ready',
    routes: ['/jobs', '/jobs/:id'],
    feature_dependencies: [
      { depends_on_feature_key: 'directory_enabled', dependency_type: 'requires', notes: 'Uses profile data' },
    ],
    feature_role_permissions: [
      { role: 'alumni', permission_key: 'view:jobs' },
      { role: 'alumni', permission_key: 'apply:jobs' },
      { role: 'employer', permission_key: 'post:jobs' },
    ],
    backend_bindings: {
      tables: ['jobs', 'job_applications'],
      rpcs: ['search_jobs'],
      rls_verified: true,
    },
    source_manifest_path: 'src/features/jobs/manifest.json',
  },
  {
    feature_key: 'mentorship_enabled',
    module: 'mentorship',
    display_name: 'Mentorship',
    description: 'Request and schedule mentorship sessions.',
    readiness_status: 'ready',
    routes: ['/mentorship', '/mentorship/requests'],
    feature_dependencies: [
      { depends_on_feature_key: 'messaging_enabled', dependency_type: 'recommends', notes: 'Better with messaging' },
    ],
    feature_role_permissions: [
      { role: 'alumni', permission_key: 'request:mentorship' },
      { role: 'admin', permission_key: 'manage:mentorship' },
    ],
    backend_bindings: {
      tables: ['mentorships', 'mentorship_sessions'],
      rpcs: ['request_mentorship'],
      rls_verified: true,
    },
    source_manifest_path: 'src/features/mentorship/manifest.json',
  },
  {
    feature_key: 'messaging_enabled',
    module: 'messaging',
    display_name: 'Messaging',
    description: 'Direct messaging between users.',
    readiness_status: 'in_progress',
    routes: ['/messages'],
    feature_dependencies: [],
    feature_role_permissions: [
      { role: 'alumni', permission_key: 'send:messages' },
    ],
    backend_bindings: {
      tables: ['messages', 'conversations'],
      rpcs: ['send_message'],
      rls_verified: true,
    },
    source_manifest_path: 'src/features/messaging/manifest.json',
  },
  {
    feature_key: 'notifications_enabled',
    module: 'notifications',
    display_name: 'Notifications',
    description: 'Push and in-app notifications.',
    readiness_status: 'planned',
    routes: ['/notifications'],
    feature_dependencies: [
      { depends_on_feature_key: 'messaging_enabled', dependency_type: 'recommends', notes: 'For message notifications' },
    ],
    feature_role_permissions: [
      { role: 'alumni', permission_key: 'view:notifications' },
    ],
    backend_bindings: {
      tables: ['notifications'],
      rpcs: ['get_notifications'],
      rls_verified: false,
    },
    source_manifest_path: 'src/features/notifications/manifest.json',
  },
];

export const mockPackages = [
  {
    id: '00000000-0000-0000-0000-000000000011',
    package_key: 'alumni_connect',
    display_name: 'Alumni Connect',
    description: 'Alumni directory, groups, events, messaging, mentorship, and job referral network.',
    tier_order: 0,
    price_monthly_cents: 0,
    price_annual_cents: 0,
    is_custom: false,
    metadata: { max_users: 100, support: 'community' },
    package_features: [
      { feature_key: 'directory_enabled', is_included: true, is_addon: false },
      { feature_key: 'jobs_enabled', is_included: true, is_addon: false },
      { feature_key: 'mentorship_enabled', is_included: true, is_addon: false },
    ],
  },
  {
    id: '00000000-0000-0000-0000-000000000012',
    package_key: 'placements',
    display_name: 'Placements',
    description: 'Placement drives, company CRM, applicant tracking, batch eligibility, and placement reports.',
    tier_order: 1,
    price_monthly_cents: 4900,
    price_annual_cents: 49900,
    is_custom: false,
    metadata: { max_users: 1000, support: 'email' },
    package_features: [
      { feature_key: 'directory_enabled', is_included: true, is_addon: false },
      { feature_key: 'jobs_enabled', is_included: true, is_addon: false },
      { feature_key: 'mentorship_enabled', is_included: true, is_addon: false },
      { feature_key: 'messaging_enabled', is_included: true, is_addon: false },
      { feature_key: 'notifications_enabled', is_included: true, is_addon: false },
    ],
  },
  {
    id: '00000000-0000-0000-0000-000000000013',
    package_key: 'complete_campus',
    display_name: 'Complete Campus',
    description: 'Everything in Alumni Connect + Placements, cross-module analytics, and all add-ons included.',
    tier_order: 2,
    price_monthly_cents: 0,
    price_annual_cents: 0,
    is_custom: true,
    metadata: { max_users: null, support: 'dedicated' },
    package_features: [
      { feature_key: 'directory_enabled', is_included: true, is_addon: false },
      { feature_key: 'jobs_enabled', is_included: true, is_addon: false },
      { feature_key: 'mentorship_enabled', is_included: true, is_addon: false },
      { feature_key: 'messaging_enabled', is_included: true, is_addon: false },
      { feature_key: 'notifications_enabled', is_included: true, is_addon: false },
    ],
  },
  {
    id: '00000000-0000-0000-0000-000000000014',
    package_key: 'plus',
    display_name: 'Plus',
    description: 'Messaging + notifications add-on.',
    tier_order: 10,
    price_monthly_cents: 900,
    price_annual_cents: 9000,
    is_custom: false,
    metadata: { addon: true },
    package_features: [
      { feature_key: 'messaging_enabled', is_included: true, is_addon: true },
      { feature_key: 'notifications_enabled', is_included: true, is_addon: true },
    ],
  },
  {
    id: '00000000-0000-0000-0000-000000000015',
    package_key: 'employer_pro',
    display_name: 'Employer Pro',
    description: 'Job posting add-on for employers.',
    tier_order: 11,
    price_monthly_cents: 2900,
    price_annual_cents: 29900,
    is_custom: false,
    metadata: { addon: true },
    package_features: [
      { feature_key: 'jobs_enabled', is_included: true, is_addon: true },
    ],
  },
];

export const mockTenantEntitlements = [
  {
    id: '00000000-0000-0000-0000-000000000101',
    tenant_id: '00000000-0000-0000-0000-000000000001',
    package_id: '00000000-0000-0000-0000-000000000011',
    status: 'active',
    billing_cycle: 'monthly',
    is_addon: false,
    current_period_start: '2026-07-01T00:00:00Z',
    current_period_end: null,
  },
  {
    id: '00000000-0000-0000-0000-000000000102',
    tenant_id: '00000000-0000-0000-0000-000000000001',
    package_id: '00000000-0000-0000-0000-000000000014',
    status: 'active',
    billing_cycle: 'monthly',
    is_addon: true,
    current_period_start: '2026-07-01T00:00:00Z',
    current_period_end: null,
  },
];

export const mockEntitledFeatures = {
  directory_enabled: true,
  jobs_enabled: true,
  mentorship_enabled: true,
  messaging_enabled: true,
  notifications_enabled: true,
};
