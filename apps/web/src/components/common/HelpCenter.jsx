import React, { useMemo } from 'react';
import * as Popover from '@radix-ui/react-popover';
import { useLocation, Link } from 'react-router-dom';
import {
  QuestionMarkCircleIcon,
  XMarkIcon,
  LifebuoyIcon,
  BugAntIcon,
  CommandLineIcon,
  CheckCircleIcon,
} from '@heroicons/react/24/outline';
import toast from 'react-hot-toast';
import { useAuth } from '../../contexts/AuthContext';
import { PLATFORM_ROLES } from '../../utils/roleLabels';

/**
 * HelpCenter — lightweight in-app help widget.
 *
 * Renders a floating help button (bottom-right) that opens a Radix Popover
 * with contextual, role-aware help links, support contact, bug reporting,
 * and keyboard shortcut reference.
 *
 * Accessibility:
 *  - Floating button: 48px touch target, aria-label="Help & Support"
 *  - Popover: focus trap, Tab navigation, Esc to close (Radix built-in)
 *  - Close button: aria-label="Close help"
 */
export default function HelpCenter() {
  const location = useLocation();
  const { userRole, hasPermission, isAdmin, loading } = useAuth();

  const isPlatformRole = PLATFORM_ROLES.includes(userRole);
  const canAccessSupport = hasPermission?.('platform.support.access');
  const canAccessReports = isAdmin || isPlatformRole;

  // Role-aware contextual help links.
  const helpLinks = useMemo(() => {
    const linksByRole = {
      student: [
        { label: 'How to apply for jobs', to: '/jobs' },
        { label: 'How to find a mentor', to: '/mentorship' },
        { label: 'How to complete your profile', to: '/profile' },
        { label: 'How to update placement details', to: '/profile' },
      ],
      alumni: [
        { label: 'How to give back', to: '/mentorship' },
        { label: 'How to become a mentor', to: '/mentorship/become-mentor' },
        { label: 'How to post a referral', to: '/jobs?source=alumni' },
        { label: 'How to update your profile', to: '/profile' },
      ],
      employer: [
        { label: 'How to post a job', to: '/jobs/post/select' },
        { label: 'How to manage applicants', to: '/jobs/applicants' },
        { label: 'How to manage job postings', to: '/jobs/manage' },
        { label: 'How to edit company profile', to: '/company' },
      ],
      admin: [
        { label: 'How to moderate content', to: '/admin/worklist' },
        { label: 'How to invite users', to: '/admin/users' },
        { label: 'How to manage groups', to: '/admin/groups' },
        { label: 'How to view analytics', to: '/admin/analytics' },
      ],
      institute_owner: [
        { label: 'How to moderate content', to: '/admin/worklist' },
        { label: 'How to invite users', to: '/admin/invites' },
        { label: 'How to manage placement drives', to: '/placement-staff/drives' },
        { label: 'How to manage companies', to: '/placement-staff/companies' },
        { label: 'How to view analytics', to: '/admin/analytics' },
        { label: 'How to manage institution settings', to: '/admin/settings' },
      ],
      institute_admin: [
        { label: 'How to moderate content', to: '/admin/worklist' },
        { label: 'How to invite users', to: '/admin/invites' },
        { label: 'How to manage groups', to: '/admin/groups' },
        { label: 'How to view analytics', to: '/admin/analytics' },
        { label: 'How to manage institution settings', to: '/admin/settings' },
      ],
      placement_officer: [
        { label: 'How to manage placement drives', to: '/placement-staff/drives' },
        { label: 'How to invite users', to: '/admin/users' },
        { label: 'How to view reports', to: '/admin/reports' },
      ],
    };

    // Platform roles get platform-specific help
    if (isPlatformRole) {
      return [
        { label: 'How to manage institutions', to: '/platform/tenants' },
        { label: 'How to use Template Studio', to: '/platform/template-studio' },
        { label: 'How to manage packages', to: '/platform/packages' },
        { label: 'How to view platform health', to: '/platform/health' },
      ];
    }

    return linksByRole[userRole] || linksByRole.alumni;
  }, [userRole, isPlatformRole]);

  // Highlight links that match the current route prefix
  const isLinkActive = (to) => {
    if (!to || to === '/') return false;
    return location.pathname.startsWith(to);
  };

  const handleReportBug = (e) => {
    if (!canAccessReports) {
      e.preventDefault();
      toast('Bug reporting is available to admins', { icon: '🐛' });
    }
  };

  // While auth is loading, userRole defaults to 'alumni' (fail-closed).
  // Render only the floating button without popover content to prevent
  // a flash of wrong help links when appContext resolves.
  if (loading) {
    return (
      <button
        type="button"
        aria-label="Help & Support"
        className="fixed bottom-6 right-6 z-50 inline-flex h-12 w-12 items-center justify-center rounded-full bg-[var(--fc-primary,#0f172a)] text-white shadow-lg transition-colors hover:bg-[var(--fc-primary-hover,#1e293b)] focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-[var(--fc-primary,#0f172a)] focus-visible:ring-offset-2"
      >
        <QuestionMarkCircleIcon className="h-6 w-6" aria-hidden="true" />
      </button>
    );
  }

  return (
    <Popover.Root>
      <Popover.Trigger asChild>
        <button
          type="button"
          aria-label="Help & Support"
          className="fixed bottom-6 right-6 z-50 inline-flex h-12 w-12 items-center justify-center rounded-full bg-[var(--fc-primary,#0f172a)] text-white shadow-lg transition-colors hover:bg-[var(--fc-primary-hover,#1e293b)] focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-[var(--fc-primary,#0f172a)] focus-visible:ring-offset-2"
        >
          <QuestionMarkCircleIcon className="h-6 w-6" aria-hidden="true" />
        </button>
      </Popover.Trigger>

      <Popover.Portal>
        <Popover.Content
          sideOffset={8}
          align="end"
          side="top"
          className="z-50 w-80 max-h-[70vh] overflow-y-auto rounded-xl border border-gray-200 bg-white p-0 shadow-xl data-[state=open]:animate-in data-[state=open]:fade-in data-[state=open]:zoom-in-95 data-[state=closed]:animate-out data-[state=closed]:fade-out data-[state=closed]:zoom-out-95"
        >
          {/* Header */}
          <div className="flex items-center justify-between border-b border-gray-100 px-4 py-3">
            <div className="flex items-center gap-2">
              <LifebuoyIcon className="h-5 w-5 text-[var(--fc-primary,#0f172a)]" aria-hidden="true" />
              <h2 className="text-base font-semibold text-gray-900">Quick Help</h2>
            </div>
            <Popover.Close asChild>
              <button
                type="button"
                aria-label="Close help"
                className="inline-flex h-8 w-8 items-center justify-center rounded-md text-gray-400 hover:bg-gray-100 hover:text-gray-600 focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-[var(--fc-primary,#0f172a)]"
              >
                <XMarkIcon className="h-5 w-5" aria-hidden="true" />
              </button>
            </Popover.Close>
          </div>

          {/* Contextual help links */}
          <div className="px-4 py-3">
            <p className="mb-2 text-xs font-medium uppercase tracking-wide text-gray-500">
              Guides for you
            </p>
            <ul className="space-y-1">
              {helpLinks.map((link) => (
                <li key={link.to}>
                  <Link
                    to={link.to}
                    className={`flex items-center justify-between rounded-md px-3 py-2 text-sm transition-colors focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-[var(--fc-primary,#0f172a)] ${
                      isLinkActive(link.to)
                        ? 'bg-[var(--fc-primary-soft,rgba(15,23,42,0.08))] font-medium text-[var(--fc-primary-text,#0f172a)]'
                        : 'text-gray-700 hover:bg-gray-50'
                    }`}
                  >
                    <span>{link.label}</span>
                    {isLinkActive(link.to) && (
                      <CheckCircleIcon className="h-4 w-4 text-[var(--fc-primary,#0f172a)]" aria-hidden="true" />
                    )}
                  </Link>
                </li>
              ))}
            </ul>
          </div>

          {/* Support & Bug report */}
          <div className="border-t border-gray-100 px-4 py-3">
            <p className="mb-2 text-xs font-medium uppercase tracking-wide text-gray-500">
              Support
            </p>
            <ul className="space-y-1">
              <li>
                {canAccessSupport ? (
                  <Link
                    to="/support/tickets"
                    className="flex items-center gap-2 rounded-md px-3 py-2 text-sm text-gray-700 hover:bg-gray-50 focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-[var(--fc-primary,#0f172a)]"
                  >
                    <LifebuoyIcon className="h-4 w-4 text-gray-400" aria-hidden="true" />
                    Contact Support
                  </Link>
                ) : (
                  <a
                    href="mailto:support@forgecircle.com"
                    className="flex items-center gap-2 rounded-md px-3 py-2 text-sm text-gray-700 hover:bg-gray-50 focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-[var(--fc-primary,#0f172a)]"
                  >
                    <LifebuoyIcon className="h-4 w-4 text-gray-400" aria-hidden="true" />
                    Contact Support
                  </a>
                )}
              </li>
              <li>
                {canAccessReports ? (
                  <Link
                    to="/admin/reports"
                    onClick={handleReportBug}
                    className="flex items-center gap-2 rounded-md px-3 py-2 text-sm text-gray-700 hover:bg-gray-50 focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-[var(--fc-primary,#0f172a)]"
                  >
                    <BugAntIcon className="h-4 w-4 text-gray-400" aria-hidden="true" />
                    Report a Bug
                  </Link>
                ) : (
                  <button
                    type="button"
                    onClick={handleReportBug}
                    className="flex w-full items-center gap-2 rounded-md px-3 py-2 text-left text-sm text-gray-700 hover:bg-gray-50 focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-[var(--fc-primary,#0f172a)]"
                  >
                    <BugAntIcon className="h-4 w-4 text-gray-400" aria-hidden="true" />
                    Report a Bug
                  </button>
                )}
              </li>
            </ul>
          </div>

          {/* Keyboard shortcuts */}
          <div className="border-t border-gray-100 px-4 py-3">
            <div className="mb-2 flex items-center gap-2">
              <CommandLineIcon className="h-4 w-4 text-gray-400" aria-hidden="true" />
              <p className="text-xs font-medium uppercase tracking-wide text-gray-500">
                Keyboard Shortcuts
              </p>
            </div>
            <ul className="space-y-2">
              <li className="flex items-center justify-between text-sm text-gray-700">
                <span>Toggle sidebar</span>
                <kbd className="rounded border border-gray-300 bg-gray-50 px-2 py-0.5 text-xs font-medium text-gray-600">
                  Ctrl + B
                </kbd>
              </li>
              <li className="flex items-center justify-between text-sm text-gray-700">
                <span>Close dialogs</span>
                <kbd className="rounded border border-gray-300 bg-gray-50 px-2 py-0.5 text-xs font-medium text-gray-600">
                  Esc
                </kbd>
              </li>
            </ul>
          </div>

          <Popover.Arrow className="fill-white" />
        </Popover.Content>
      </Popover.Portal>
    </Popover.Root>
  );
}
