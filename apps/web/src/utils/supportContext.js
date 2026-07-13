// Help & Feedback OS — Support Context Utility
// Batch 1C: Detects module, route, and suggested actions from current page.

/**
 * Map a route path to a support module label.
 * @param {string} pathname
 * @returns {{ module: string, label: string, suggested_type: string }}
 */
export function detectSupportModule(pathname = window.location.pathname) {
  const p = pathname.toLowerCase();

  if (p.startsWith('/jobs')) {
    return { module: 'jobs', label: 'Job Portal', suggested_type: 'bug' };
  }
  if (p.startsWith('/events')) {
    return { module: 'events', label: 'Events', suggested_type: 'bug' };
  }
  if (p.startsWith('/mentorship')) {
    return { module: 'mentorship', label: 'Mentorship', suggested_type: 'question' };
  }
  if (p.startsWith('/groups')) {
    return { module: 'groups', label: 'Groups', suggested_type: 'bug' };
  }
  if (p.startsWith('/directory')) {
    return { module: 'directory', label: 'Directory', suggested_type: 'bug' };
  }
  if (p.startsWith('/messages')) {
    return { module: 'messages', label: 'Messages', suggested_type: 'bug' };
  }
  if (p.startsWith('/notifications')) {
    return { module: 'notifications', label: 'Notifications', suggested_type: 'bug' };
  }
  if (p.startsWith('/profile')) {
    return { module: 'profile', label: 'Profile', suggested_type: 'bug' };
  }
  if (p.startsWith('/admin')) {
    return { module: 'admin', label: 'Admin Console', suggested_type: 'access_issue' };
  }
  if (p.startsWith('/alumni-giving')) {
    return { module: 'alumni_giving', label: 'Contributions', suggested_type: 'payment_issue' };
  }
  if (p.startsWith('/news')) {
    return { module: 'news', label: 'News', suggested_type: 'bug' };
  }
  if (p.startsWith('/dashboard')) {
    return { module: 'dashboard', label: 'Dashboard', suggested_type: 'bug' };
  }
  if (p.startsWith('/login') || p.startsWith('/register') || p.startsWith('/forgot-password')) {
    return { module: 'auth', label: 'Authentication', suggested_type: 'access_issue' };
  }

  return { module: 'general', label: 'General', suggested_type: 'other' };
}

/**
 * Build a page label from the current path.
 * @param {string} pathname
 * @returns {string}
 */
export function buildPageLabel(pathname = window.location.pathname) {
  const p = pathname;
  const parts = p.split('/').filter(Boolean);
  if (parts.length === 0) return 'Home';
  return parts
    .map((part) => part.replace(/-/g, ' ').replace(/_/g, ' '))
    .map((part) => part.charAt(0).toUpperCase() + part.slice(1))
    .join(' > ');
}

/**
 * Full context for support ticket creation.
 * @returns {{ route_path: string, module: string, page_label: string, suggested_type: string }}
 */
export function getSupportContext() {
  const route = typeof window !== 'undefined' ? window.location.pathname : '/';
  const detected = detectSupportModule(route);
  return {
    route_path: route,
    module: detected.module,
    page_label: buildPageLabel(route),
    suggested_type: detected.suggested_type,
  };
}
