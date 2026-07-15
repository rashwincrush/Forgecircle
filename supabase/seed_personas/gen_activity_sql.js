#!/usr/bin/env node
/**
 * Generates activity SQL for 30 seeded personas.
 * Tables: user_activity_logs, connections, dm_threads, messages,
 *         notifications, profile_bookmarks
 *
 * Usage: node gen_activity_sql.js
 * Output: activity_batch_*.sql files (split for MCP execution)
 */
const fs = require('fs');
const path = require('path');

const personas = JSON.parse(fs.readFileSync(path.join(__dirname, 'personas.json'), 'utf8'))
  .personas.filter(p => p.role !== 'guest');

// ─── Helpers ───────────────────────────────────────────────────────────
function esc(s) {
  if (s === null || s === undefined) return 'NULL';
  return "'" + String(s).replace(/'/g, "''") + "'";
}
function jb(o) {
  if (!o || Object.keys(o).length === 0) return "'{}'::jsonb";
  return "'" + JSON.stringify(o).replace(/'/g, "''") + "'::jsonb";
}
function uuid(prefix, idx) {
  // Deterministic UUIDs for activity items
  const i = String(idx).padStart(6, '0');
  return `${prefix}-${i.slice(0, 4)}-${i.slice(4, 6)}-0000-000000000000`;
}

// ─── Persona ID maps ───────────────────────────────────────────────────
const byRole = {};
personas.forEach(p => {
  if (!byRole[p.role]) byRole[p.role] = [];
  byRole[p.role].push(p);
});

// ─── Activity Log Generator ────────────────────────────────────────────
const activityTemplates = {
  alumni: [
    { action: 'profile_view', resource_type: 'profile', route: '/directory', meta: { source: 'directory_search' } },
    { action: 'login', resource_type: 'auth', route: '/login', meta: { method: 'email' } },
    { action: 'directory_search', resource_type: 'directory', route: '/directory', meta: { filters: { department: 'CSE', graduation_year: 2015 } } },
    { action: 'mentorship_session_complete', resource_type: 'mentorship', route: '/mentorship', meta: { duration_min: 45 } },
    { action: 'job_post_view', resource_type: 'job', route: '/jobs', meta: { company: 'Google' } },
    { action: 'event_rsvp', resource_type: 'event', route: '/events', meta: { event_name: 'Alumni Meet 2024' } },
    { action: 'connection_request_sent', resource_type: 'connection', route: '/network', meta: {} },
    { action: 'profile_update', resource_type: 'profile', route: '/settings', meta: { fields: ['headline', 'bio'] } },
    { action: 'news_article_read', resource_type: 'news', route: '/news', meta: { article_title: 'Campus placements 2024' } },
    { action: 'group_join', resource_type: 'group', route: '/groups', meta: { group_name: 'CSE Alumni 2012' } },
  ],
  student: [
    { action: 'login', resource_type: 'auth', route: '/login', meta: { method: 'email' } },
    { action: 'job_search', resource_type: 'jobs', route: '/jobs', meta: { filters: { role: 'SDE', location: 'Bangalore' } } },
    { action: 'job_application_submit', resource_type: 'job_application', route: '/jobs', meta: { company: 'Google' } },
    { action: 'mentorship_request_sent', resource_type: 'mentorship', route: '/mentorship', meta: { topic: 'career guidance' } },
    { action: 'resume_upload', resource_type: 'resume', route: '/profile', meta: { file_type: 'pdf' } },
    { action: 'profile_view', resource_type: 'profile', route: '/directory', meta: { source: 'mentor_directory' } },
    { action: 'event_view', resource_type: 'event', route: '/events', meta: {} },
    { action: 'placement_drive_view', resource_type: 'placement_drive', route: '/placements', meta: {} },
    { action: 'profile_update', resource_type: 'profile', route: '/settings', meta: { fields: ['skills', 'headline'] } },
    { action: 'connection_request_sent', resource_type: 'connection', route: '/network', meta: {} },
  ],
  employer: [
    { action: 'login', resource_type: 'auth', route: '/login', meta: { method: 'email' } },
    { action: 'job_post_create', resource_type: 'job', route: '/jobs/create', meta: { title: 'Senior Software Engineer' } },
    { action: 'candidate_search', resource_type: 'directory', route: '/directory', meta: { filters: { role: 'student', graduation_year: 2025 } } },
    { action: 'application_review', resource_type: 'job_application', route: '/jobs/applications', meta: { status: 'reviewing' } },
    { action: 'placement_drive_create', resource_type: 'placement_drive', route: '/placements', meta: { drive_name: 'Campus Drive 2025' } },
    { action: 'profile_view', resource_type: 'profile', route: '/directory', meta: { source: 'candidate_search' } },
    { action: 'candidate_shortlist', resource_type: 'job_application', route: '/jobs/applications', meta: {} },
    { action: 'interview_schedule', resource_type: 'interview', route: '/jobs/applications', meta: { mode: 'virtual' } },
    { action: 'offer_extend', resource_type: 'job_offer', route: '/jobs/offers', meta: {} },
    { action: 'company_profile_update', resource_type: 'profile', route: '/settings', meta: { fields: ['company_name', 'industry'] } },
  ],
  placement_officer: [
    { action: 'login', resource_type: 'auth', route: '/login', meta: { method: 'email' } },
    { action: 'placement_drive_create', resource_type: 'placement_drive', route: '/placements', meta: { drive_name: 'TCS Campus Drive' } },
    { action: 'student_eligibility_check', resource_type: 'placement', route: '/placements/eligibility', meta: {} },
    { action: 'employer_outreach', resource_type: 'employer', route: '/placements/employers', meta: { company: 'Microsoft' } },
    { action: 'placement_report_view', resource_type: 'report', route: '/placements/reports', meta: { report_type: 'placement_summary' } },
    { action: 'student_list_view', resource_type: 'student', route: '/placements/students', meta: { batch: 2025 } },
    { action: 'drive_status_update', resource_type: 'placement_drive', route: '/placements', meta: { status: 'active' } },
    { action: 'profile_view', resource_type: 'profile', route: '/directory', meta: { source: 'placement_dashboard' } },
    { action: 'notification_broadcast', resource_type: 'notification', route: '/placements/notify', meta: { audience: 'students' } },
    { action: 'placement_stats_view', resource_type: 'analytics', route: '/placements/analytics', meta: {} },
  ],
  admin: [
    { action: 'login', resource_type: 'auth', route: '/admin/login', meta: { method: 'email' } },
    { action: 'user_approval', resource_type: 'profile', route: '/admin/approvals', meta: { action: 'approve' } },
    { action: 'user_rejection', resource_type: 'profile', route: '/admin/approvals', meta: { action: 'reject' } },
    { action: 'user_list_view', resource_type: 'profile', route: '/admin/users', meta: { filters: { role: 'alumni' } } },
    { action: 'job_moderation', resource_type: 'job', route: '/admin/jobs', meta: { action: 'approve' } },
    { action: 'report_view', resource_type: 'report', route: '/admin/reports', meta: { report_type: 'user_growth' } },
    { action: 'system_config_update', resource_type: 'config', route: '/admin/settings', meta: { section: 'email' } },
    { action: 'news_article_publish', resource_type: 'news', route: '/admin/news', meta: { title: 'Placement season kicks off' } },
    { action: 'event_create', resource_type: 'event', route: '/admin/events', meta: { event_name: 'Career Fair 2025' } },
    { action: 'analytics_view', resource_type: 'analytics', route: '/admin/analytics', meta: { dashboard: 'overview' } },
  ],
  super_admin: [
    { action: 'login', resource_type: 'auth', route: '/admin/login', meta: { method: 'email' } },
    { action: 'admin_user_create', resource_type: 'admin', route: '/admin/users', meta: { role: 'admin' } },
    { action: 'feature_flag_toggle', resource_type: 'feature_flag', route: '/admin/features', meta: { flag: 'mentorship_v2', enabled: true } },
    { action: 'system_health_check', resource_type: 'system', route: '/admin/system', meta: {} },
    { action: 'migration_apply', resource_type: 'migration', route: '/admin/system', meta: { name: 'add_notification_preferences' } },
    { action: 'role_assign', resource_type: 'profile', route: '/admin/users', meta: { role: 'placement_officer' } },
    { action: 'audit_log_view', resource_type: 'audit', route: '/admin/audit', meta: {} },
    { action: 'tenant_config_update', resource_type: 'tenant', route: '/admin/tenant', meta: { section: 'branding' } },
    { action: 'security_alert_ack', resource_type: 'security', route: '/admin/security', meta: { alert_type: 'failed_login_spike' } },
    { action: 'global_analytics_view', resource_type: 'analytics', route: '/admin/analytics', meta: { dashboard: 'global' } },
  ],
};

// ─── Generate Activity Logs ────────────────────────────────────────────
function genActivityLogs() {
  const rows = [];
  let idx = 1;
  personas.forEach(p => {
    const templates = activityTemplates[p.role] || activityTemplates.student;
    // 8-10 activities per persona, spread over last 30 days
    const count = 8 + (idx % 3);
    for (let i = 0; i < count; i++) {
      const t = templates[i % templates.length];
      const daysAgo = Math.floor(Math.random() * 30);
      const hoursAgo = Math.floor(Math.random() * 24);
      const ts = `now() - interval '${daysAgo} days ${hoursAgo} hours'`;
      rows.push(
        `  (${esc(t.action)}, ${esc(p.id)}, ${esc(t.resource_type)}, NULL, ${jb(t.meta)}, NULL, ${esc(t.route)}, NULL, ${jb({ device: 'desktop', browser: 'chrome' })}, ${ts})`
      );
      idx++;
    }
  });
  const header = `INSERT INTO user_activity_logs (action, user_id, resource_type, resource_id, metadata, ip_address, route, ua, meta, created_at) VALUES`;
  return header + '\n' + rows.join(',\n') + ';';
}

// ─── Generate Connections ──────────────────────────────────────────────
function genConnections() {
  const rows = [];
  const all = personas;
  // Create connections between alumni and students, alumni and alumni, etc.
  const connectionPairs = [
    // Alumni -> Student (mentorship-style)
    [byRole.alumni[0], byRole.student[0], 'accepted'],
    [byRole.alumni[0], byRole.student[1], 'accepted'],
    [byRole.alumni[1], byRole.student[2], 'pending'],
    [byRole.alumni[3], byRole.student[3], 'accepted'],
    [byRole.alumni[2], byRole.student[4], 'rejected'],
    // Alumni -> Alumni
    [byRole.alumni[0], byRole.alumni[1], 'accepted'],
    [byRole.alumni[2], byRole.alumni[4], 'accepted'],
    // Student -> Student
    [byRole.student[0], byRole.student[1], 'accepted'],
    [byRole.student[2], byRole.student[4], 'pending'],
    // Employer -> Alumni (recruitment)
    [byRole.employer[0], byRole.alumni[0], 'accepted'],
    [byRole.employer[1], byRole.alumni[3], 'accepted'],
    // Employer -> Student (campus recruiting)
    [byRole.employer[0], byRole.student[0], 'accepted'],
    [byRole.employer[2], byRole.student[1], 'pending'],
    // Placement Officer -> Employer
    [byRole.placement_officer[0], byRole.employer[0], 'accepted'],
    [byRole.placement_officer[1], byRole.employer[1], 'accepted'],
    // Placement Officer -> Student
    [byRole.placement_officer[0], byRole.student[0], 'accepted'],
    [byRole.placement_officer[0], byRole.student[2], 'accepted'],
    // Admin -> Alumni
    [byRole.admin[0], byRole.alumni[0], 'accepted'],
  ];
  connectionPairs.forEach(([req, rec, status]) => {
    if (!req || !rec) return;
    const daysAgo = Math.floor(Math.random() * 20) + 1;
    rows.push(
      `  (${esc(req.id)}, ${esc(rec.id)}, ${esc(status)}, now() - interval '${daysAgo} days')`
    );
  });
  const header = `INSERT INTO connections (requester_id, addressee_id, status, created_at) VALUES`;
  return header + '\n' + rows.join(',\n') + ';';
}

// ─── Generate DM Threads + Messages ────────────────────────────────────
function genDmThreadsAndMessages() {
  const threadRows = [];
  const messageRows = [];
  const threadPairs = [
    [byRole.alumni[0], byRole.student[0], 'mentorship', [
      { sender: 0, text: 'Hi Karthik, I saw your profile on ForgeCircle. I mentor CSE students — would you like a session?' },
      { sender: 1, text: 'Thank you sir! I would love to get guidance on system design interviews.' },
      { sender: 0, text: 'Great. Let\'s schedule a 45-min call next week. Send me your availability.' },
      { sender: 1, text: 'Sure! I am free Tuesday and Thursday afternoons.' },
    ]],
    [byRole.alumni[1], byRole.student[2], 'mentorship', [
      { sender: 0, text: 'Aditya, I noticed you haven\'t updated your skills section. Recruiters filter by skills.' },
      { sender: 1, text: 'I know, I keep postponing it. Thanks for the nudge.' },
    ]],
    [byRole.employer[0], byRole.student[0], 'recruitment', [
      { sender: 0, text: 'Hi Karthik, we reviewed your application for SDE-1 at Google. Would you be available for a technical interview?' },
      { sender: 1, text: 'Yes absolutely! I am available any day next week.' },
      { sender: 0, text: 'Great. I\'ll send a calendar invite for Monday 10 AM. It will be a DSA + system design round.' },
    ]],
    [byRole.placement_officer[0], byRole.employer[0], 'placement', [
      { sender: 0, text: 'Hi, this is the placement officer at ForgeCircle. We\'d love to host Google for our campus drive in February.' },
      { sender: 1, text: 'Thanks for reaching out. We can participate. Can you share the student eligibility criteria?' },
      { sender: 0, text: 'Of course. CGPA 7.5+, no active backlogs. CSE, IT, ECE eligible. I\'ll send the full details.' },
    ]],
    [byRole.admin[0], byRole.alumni[2], 'system', [
      { sender: 0, text: 'Vikram, your alumni verification is pending. Could you upload your degree certificate?' },
      { sender: 1, text: 'Apologies for the delay. I\'ll upload it today.' },
    ]],
    [byRole.alumni[0], byRole.alumni[1], 'networking', [
      { sender: 0, text: 'Priya, long time! Saw you moved to Flipkart. How\'s the PM life?' },
      { sender: 1, text: 'Hey Arjun! It\'s been intense but rewarding. How\'s Google?' },
      { sender: 0, text: 'Good. Leading a new team. We should catch up over coffee sometime.' },
    ]],
  ];

  let threadIdx = 1;
  threadPairs.forEach(([userA, userB, ctx, msgs]) => {
    if (!userA || !userB) return;
    const threadId = uuid('a0000000-0000-0000', threadIdx);
    const daysAgo = Math.floor(Math.random() * 15) + 1;
    threadRows.push(
      `  (${esc(threadId)}, ${esc(userA.id)}, ${esc(userB.id)}, now() - interval '${daysAgo} days', now() - interval '${Math.max(0, daysAgo - 2)} days', ${esc(msgs[msgs.length-1].text.slice(0, 80))}, ${esc(ctx)})`
    );
    msgs.forEach((m, mi) => {
      const sender = m.sender === 0 ? userA : userB;
      const recipient = m.sender === 0 ? userB : userA;
      const msgTs = `now() - interval '${daysAgo - mi} days ${mi * 2} hours'`;
      messageRows.push(
        `  (${esc(threadId)}, ${esc(sender.id)}, ${esc(recipient.id)}, ${esc(m.text)}, ${msgTs}, ${mi < msgs.length - 1 ? msgTs : 'NULL'})`
      );
    });
    threadIdx++;
  });

  const threadSql = `INSERT INTO dm_threads (id, user_a, user_b, created_at, last_message_at, last_message_excerpt, context_type) VALUES\n` +
    threadRows.join(',\n') + ';';
  const msgSql = `INSERT INTO messages (conversation_id, sender_id, recipient_id, content, created_at, read_at) VALUES\n` +
    messageRows.join(',\n') + ';';
  return threadSql + '\n\n' + msgSql;
}

// ─── Generate Notifications ─────────────────────────────────────────────
function genNotifications() {
  const rows = [];
  const notifTemplates = {
    alumni: [
      { title: 'New mentorship request', message: 'Karthik Iyer has requested a mentorship session with you.', module: 'mentorship', type: 'mentorship_request' },
      { title: 'Connection accepted', message: 'Priya Sharma accepted your connection request.', module: 'system', type: 'connection_accepted' },
      { title: 'New job posting', message: 'A new Senior Engineer role at Microsoft matches your profile.', module: 'jobs', type: 'job_match' },
      { title: 'Alumni meet reminder', message: 'Alumni Meet 2024 is scheduled for this Saturday at 6 PM.', module: 'events', type: 'event_reminder' },
    ],
    student: [
      { title: 'Mentorship session scheduled', message: 'Your session with Arjun Mehta is confirmed for Tuesday 4 PM.', module: 'mentorship', type: 'mentorship_scheduled' },
      { title: 'New job match', message: 'Google is hiring SDE-1 — you match 8 out of 10 requirements.', module: 'jobs', type: 'job_match' },
      { title: 'Application status update', message: 'Your application to Google has moved to interview stage.', module: 'jobs', type: 'application_status' },
      { title: 'Placement drive announced', message: 'TCS campus drive is scheduled for February 15.', module: 'system', type: 'placement_drive' },
    ],
    employer: [
      { title: 'New application received', message: 'Karthik Iyer applied for Senior Software Engineer role.', module: 'jobs', type: 'new_application' },
      { title: 'Placement drive confirmed', message: 'Your campus drive at ForgeCircle has been approved.', module: 'system', type: 'drive_confirmed' },
      { title: 'Candidate shortlist ready', message: '5 candidates have been shortlisted for interview.', module: 'jobs', type: 'shortlist_ready' },
    ],
    placement_officer: [
      { title: 'New employer registered', message: 'Microsoft has registered as an employer on ForgeCircle.', module: 'system', type: 'employer_registered' },
      { title: 'Drive approval needed', message: 'Google campus drive requires your approval.', module: 'system', type: 'drive_approval' },
      { title: 'Placement report ready', message: 'Monthly placement report for January is available.', module: 'system', type: 'report_ready' },
    ],
    admin: [
      { title: 'New approval pending', message: '3 alumni profiles are awaiting verification.', module: 'moderation', type: 'approval_pending' },
      { title: 'Job moderation needed', message: '2 job posts require moderation review.', module: 'moderation', type: 'job_moderation' },
      { title: 'System alert', message: 'Failed login attempts spiked 40% in the last hour.', module: 'system', type: 'security_alert' },
    ],
    super_admin: [
      { title: 'Migration completed', message: 'Migration add_notification_preferences applied successfully.', module: 'system', type: 'migration_complete' },
      { title: 'Feature flag updated', message: 'mentorship_v2 feature flag has been enabled.', module: 'system', type: 'feature_flag' },
      { title: 'New admin user', message: 'A new admin user has been created by super admin.', module: 'system', type: 'admin_created' },
    ],
  };

  let idx = 1;
  personas.forEach(p => {
    const templates = notifTemplates[p.role] || notifTemplates.student;
    templates.forEach((t, ti) => {
      const daysAgo = Math.floor(Math.random() * 14) + 1;
      const isRead = ti < 2; // First 2 are read
      rows.push(
        `  (${esc(p.id)}, ${esc(t.title)}, ${esc(t.message)}, NULL, ${isRead ? 'true' : 'false'}, ${isRead ? `now() - interval '${daysAgo - 1} days'` : 'NULL'}, ${esc(t.type)}, ${esc(t.module)}::notification_module, 'user'::notification_audience_enum, ${jb({})}, now() - interval '${daysAgo} days')`
      );
      idx++;
    });
  });

  const header = `INSERT INTO notifications (recipient_id, title, message, link, is_read, read_at, type, module, audience, metadata, created_at) VALUES`;
  return header + '\n' + rows.join(',\n') + ';';
}

// ─── Generate Profile Bookmarks ─────────────────────────────────────────
function genBookmarks() {
  const rows = [];
  // Students bookmark alumni (mentors)
  const bookmarkPairs = [
    [byRole.student[0], byRole.alumni[0], 'Great mentor for system design'],
    [byRole.student[0], byRole.alumni[1], 'PM career path reference'],
    [byRole.student[1], byRole.alumni[3], 'Design career inspiration'],
    [byRole.student[2], byRole.alumni[2], 'Finance career guide'],
    [byRole.student[3], byRole.alumni[0], 'Research + industry bridge'],
    [byRole.student[4], byRole.alumni[1], 'Networking contact'],
    // Employers bookmark students (candidates)
    [byRole.employer[0], byRole.student[0], 'Strong DSA profile, shortlist for Google'],
    [byRole.employer[0], byRole.student[1], 'ML experience, good for research roles'],
    [byRole.employer[1], byRole.student[3], 'Research publications, unique candidate'],
    // Placement officers bookmark students
    [byRole.placement_officer[0], byRole.student[0], 'Top performer, TCS eligible'],
    [byRole.placement_officer[0], byRole.student[2], 'Needs placement support'],
  ];
  bookmarkPairs.forEach(([user, profile, note]) => {
    if (!user || !profile) return;
    const daysAgo = Math.floor(Math.random() * 10) + 1;
    rows.push(
      `  (${esc(user.id)}, ${esc(profile.id)}, ${esc(note)}, now() - interval '${daysAgo} days')`
    );
  });
  const header = `INSERT INTO profile_bookmarks (user_id, profile_id, notes, created_at) VALUES`;
  return header + '\n' + rows.join(',\n') + ';';
}

// ─── Assemble & Split ───────────────────────────────────────────────────
const allSql = [
  '-- Activity Logs --\n' + genActivityLogs(),
  '-- Connections --\n' + genConnections(),
  '-- DM Threads + Messages --\n' + genDmThreadsAndMessages(),
  '-- Notifications --\n' + genNotifications(),
  '-- Profile Bookmarks --\n' + genBookmarks(),
];

// Write each section as a separate file for MCP execution
const sections = ['activity_logs', 'connections', 'dm_threads_messages', 'notifications', 'bookmarks'];
allSql.forEach((sql, i) => {
  const fname = `activity_${sections[i]}.sql`;
  fs.writeFileSync(path.join(__dirname, fname), sql);
  console.log(`${fname}: ${sql.length} chars`);
});

console.log(`\nTotal personas with activity: ${personas.length}`);
