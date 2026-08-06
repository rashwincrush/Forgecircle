import { getEffectiveRole } from '../utils/roleRouting';

// Help & Feedback OS — Deterministic Support Command / Quick Action Registry
// Batch 1C: No AI. No dynamic execution. Role-aware, route-aware.

/**
 * @typedef {('alumni'|'student'|'employer'|'admin'|'institute_owner')} AppRole
 */

/**
 * @typedef {Object} SupportAction
 * @property {string} id
 * @property {string} label
 * @property {AppRole[]} roles
 * @property {string[]} [routes]
 * @property {string} [icon]
 * @property {string} actionType - 'route' | 'form' | 'contact'
 * @property {string} [payload]
 */

/** @type {SupportAction[]} */
const ALL_ACTIONS = [
  // Global actions (available to all approved roles)
  { id: 'report_bug', label: 'Report a Bug', roles: ['alumni', 'student', 'employer', 'admin', 'institute_owner'], actionType: 'form', payload: 'bug' },
  { id: 'suggest_improvement', label: 'Suggest Improvement', roles: ['alumni', 'student', 'employer', 'admin', 'institute_owner'], actionType: 'form', payload: 'improvement' },
  { id: 'request_feature', label: 'Request a Feature', roles: ['alumni', 'student', 'employer', 'admin', 'institute_owner'], actionType: 'form', payload: 'feature' },
  { id: 'ask_question', label: 'Ask a Question', roles: ['alumni', 'student', 'employer', 'admin', 'institute_owner'], actionType: 'form', payload: 'question' },
  { id: 'view_my_tickets', label: 'View My Tickets', roles: ['alumni', 'student', 'employer', 'admin', 'institute_owner'], actionType: 'route', payload: '/dashboard' },
  { id: 'search_help', label: 'Search Help', roles: ['alumni', 'student', 'employer', 'admin', 'institute_owner'], actionType: 'route', payload: '/help' },
  { id: 'contact_admin', label: 'Contact Support', roles: ['alumni', 'student', 'employer', 'admin', 'institute_owner'], actionType: 'route', payload: '/contact' },

  // Student-specific
  { id: 'my_job_applications', label: 'My Job Applications', roles: ['student'], actionType: 'route', payload: '/my-applications', routes: ['/jobs'] },
  { id: 'my_mentorship_requests_student', label: 'My Mentorship Requests', roles: ['student'], actionType: 'route', payload: '/mentorship', routes: ['/mentorship'] },

  // Alumni-specific
  { id: 'my_job_applications_alumni', label: 'My Job Applications', roles: ['alumni'], actionType: 'route', payload: '/my-applications', routes: ['/jobs'] },
  { id: 'my_mentorship_requests_alumni', label: 'My Mentorship Requests', roles: ['alumni'], actionType: 'route', payload: '/mentorship', routes: ['/mentorship'] },
  { id: 'post_job', label: 'Post a Job', roles: ['alumni', 'employer'], actionType: 'route', payload: '/jobs/post', routes: ['/jobs'] },
  { id: 'my_contributions', label: 'My Contributions', roles: ['alumni'], actionType: 'route', payload: '/alumni-giving/my-contributions', routes: ['/alumni-giving'] },

  // Employer-specific
  { id: 'my_job_posts', label: 'My Job Posts', roles: ['employer'], actionType: 'route', payload: '/jobs', routes: ['/jobs'] },
  { id: 'view_applicants', label: 'View Applicants', roles: ['employer'], actionType: 'route', payload: '/jobs', routes: ['/jobs'] },

  // Admin / platform_owner
  { id: 'open_feedback_report', label: 'Open Feedback Report', roles: ['institute_owner'], actionType: 'route', payload: '/admin/feedback' },
  { id: 'pending_approvals', label: 'Pending Approvals', roles: ['admin', 'institute_owner'], actionType: 'route', payload: '/admin/users' },
  { id: 'open_bugs_tracker', label: 'Bugs & Issues', roles: ['institute_owner'], actionType: 'route', payload: '/support/tickets' },
];

/**
 * Filter actions by current role.
 * @param {AppRole|null|undefined} role
 * @param {string} [currentRoute]
 * @returns {SupportAction[]}
 */
export function getActionsForRole(role, currentRoute = '') {
  if (!role) return [];
  const route = (currentRoute || '').toLowerCase();
  const effectiveRole = getEffectiveRole(role) || role;

  return ALL_ACTIONS.filter((action) => {
    // Role check: canonicalize both sides so platform_owner maps to platform_owner, etc.
    const actionRoles = action.roles.map((r) => getEffectiveRole(r) || r);
    if (!actionRoles.includes(effectiveRole)) return false;

    // Route context check (if defined, only show on matching routes)
    if (action.routes && action.routes.length > 0) {
      const match = action.routes.some((r) => route.startsWith(r.toLowerCase()));
      if (!match) return false;
    }

    return true;
  });
}

/**
 * Get a single action by ID.
 * @param {string} id
 * @returns {SupportAction|undefined}
 */
export function getActionById(id) {
  return ALL_ACTIONS.find((a) => a.id === id);
}

export { ALL_ACTIONS };
