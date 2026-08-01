import { useEffect } from 'react';
import { useAuth } from '../../contexts/AuthContext';

const ROLE_MANIFESTS = {
  alumni: '/manifest-alumni.json',
  student: '/manifest-student.json',
  employer: '/manifest-employer.json',
  admin: '/manifest-admin.json',
  platform_owner: '/manifest-platform_owner.json',
  placement_officer: '/manifest-placement_officer.json',
};

/**
 * Updates the PWA manifest link based on the authenticated user's role.
 *
 * This gives each role a tailored start URL and shortcuts when the app is
 * installed to the home screen, without requiring separate entry points.
 */
export default function PWAMetaManager() {
  const { profile } = useAuth();
  const role = profile?.role || 'alumni';

  useEffect(() => {
    const manifestHref = ROLE_MANIFESTS[role] || ROLE_MANIFESTS.alumni;
    let link = document.querySelector('link[rel="manifest"]');
    if (!link) {
      link = document.createElement('link');
      link.rel = 'manifest';
      document.head.appendChild(link);
    }
    if (link.href !== new URL(manifestHref, window.location.origin).href) {
      link.href = manifestHref;
    }
  }, [role]);

  return null;
}
