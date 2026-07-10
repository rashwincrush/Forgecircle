import React, { useMemo } from 'react';
import { useSearchParams, useNavigate } from 'react-router-dom';
import { useMentorshipRoleContext } from '../../hooks/useMentorshipRoleContext.js';
import { useFeatureFlag } from '../../hooks/useFeatureFlag.js';
import clsx from 'clsx';
import MobileTabSheet from '../common/MobileTabSheet';

/**
 * Role-aware tab navigation for mentorship module.
 * Uses query params (?tab=...) instead of separate routes.
 * Shows different tabs based on role: mentee-only, mentor-only, or dual-role.
 */
export default function MentorshipTabs() {
  const [searchParams] = useSearchParams();
  const navigate = useNavigate();
  const roleContext = useMentorshipRoleContext();
  const mentorshipEnabled = useFeatureFlag('mentorship_enabled');

  const tabParam = searchParams.get('tab');

  // Build role-aware tab configuration
  const tabs = useMemo(() => {
    // eslint-disable-next-line no-unused-vars
    const { isMenteeApproved, hasMentorProfile, isDualRole, isStudent, menteeActiveCount, menteeRequestsSentCount, menteeRequestsReceivedCount } = roleContext;

    const allTabs = [];

    // Mentee-only tabs (student or alumni without an approved mentor profile)
    if (isMenteeApproved && !hasMentorProfile) {
      allTabs.push(
        { key: 'find', label: 'Find Mentors', icon: '🔍' },
        { key: 'mentee', label: 'My Mentors', icon: '👥' },
        { key: 'requests', label: 'My Requests', icon: '📨', sub: 'sent' },
        { key: 'plans', label: 'Plans', icon: '📋' },
        { key: 'appointments', label: 'Appointments', icon: '📅' },
        { key: 'programs', label: 'Programs', icon: '🎯' },
        { key: 'settings', label: 'Settings', icon: '⚙️', mode: 'mentor' }
      );
    }

    // Approved mentor (active status) — may be pure mentor or dual-role
    else if (hasMentorProfile && roleContext.mentorStatus === 'approved') {
      // Core mentor tabs always visible for approved mentors
      const mentorTabs = [
        { key: 'mentor', label: 'My Mentees', icon: '🎓' },
        { key: 'requests', label: 'Requests', icon: '📨', sub: 'received' },
        { key: 'plans', label: 'Plans', icon: '📋' },
        { key: 'appointments', label: 'Appointments', icon: '📅' },
        { key: 'programs', label: 'Programs', icon: '🎯' },
        { key: 'settings', label: 'Settings', icon: '⚙️', mode: 'mentor' }
      ];

      // Dual-role: also show mentee tabs
      if (isMenteeApproved) {
        allTabs.push(
          { key: 'find', label: 'Find Mentors', icon: '🔍' },
          { key: 'mentee', label: 'My Mentors', icon: '👥' }
        );
        // Remove forced 'received' sub for dual-role so panel can default appropriately
        mentorTabs[1] = { key: 'requests', label: 'Requests', icon: '📨' };
      }

      allTabs.push(...mentorTabs);
    }

    // Pending or rejected mentor applicant — settings/status only
    else if (hasMentorProfile) {
      allTabs.push(
        { key: 'settings', label: 'Settings', icon: '⚙️', mode: 'mentor' },
        { key: 'programs', label: 'Programs', icon: '🎯' }
      );
    }

    // Fallback: basic tabs for unapproved or edge-case users
    else {
      allTabs.push(
        { key: 'find', label: 'Find Mentors', icon: '🔍' },
        { key: 'programs', label: 'Programs', icon: '🎯' },
        { key: 'settings', label: 'Settings', icon: '⚙️', mode: 'mentor' }
      );
    }

    return allTabs;
  }, [roleContext]);

  // Mirror MentorshipHub defaultTab logic so the highlighted tab
  // always matches the rendered panel when no explicit ?tab= is set.
  const defaultTab = useMemo(() => {
    const {
      isDualRole,
      hasMentorProfile,
      isMenteeApproved,
      menteeActiveCount,
      menteeRequestsSentCount,
      menteeRequestsReceivedCount,
    } = roleContext || {};

    if (isDualRole) {
      const hasPendingRequests =
        (menteeRequestsSentCount && menteeRequestsSentCount > 0) ||
        (menteeRequestsReceivedCount && menteeRequestsReceivedCount > 0);
      return hasPendingRequests ? 'requests' : 'mentee';
    }

    if (hasMentorProfile && !isMenteeApproved) {
      return 'mentor';
    }

    if (isMenteeApproved && !hasMentorProfile) {
      const hasActiveMentors = menteeActiveCount && menteeActiveCount > 0;
      const hasSentRequests = menteeRequestsSentCount && menteeRequestsSentCount > 0;
      return hasActiveMentors || hasSentRequests ? 'mentee' : 'find';
    }

    return 'find';
  }, [roleContext]);

  const activeTab = tabParam || defaultTab;

  const handleTabClick = (tab) => {
    const params = new URLSearchParams();
    params.set('tab', tab.key);

    // Add sub-param if specified
    if (tab.sub) {
      params.set('sub', tab.sub);
    }

    // Add mode-param if specified
    if (tab.mode) {
      params.set('mode', tab.mode);
    }

    navigate(`/mentorship?${params.toString()}`);
  };

  const handleKeyDown = (event, index) => {
    if (!tabs || tabs.length === 0) return;

    if (event.key === 'ArrowRight' || event.key === 'ArrowLeft') {
      event.preventDefault();
      const direction = event.key === 'ArrowRight' ? 1 : -1;
      const nextIndex = (index + direction + tabs.length) % tabs.length;
      const nextTab = tabs[nextIndex];
      if (nextTab) {
        handleTabClick(nextTab);
      }
    }
  };

  if (!mentorshipEnabled || tabs.length === 0) return null;

  return (
    <>
      {/* Mobile: bottom-sheet tab switcher */}
      <div className="md:hidden border-b border-slate-200 bg-white">
        <div className="max-w-5xl mx-auto">
          <MobileTabSheet
            title="Mentorship Menu"
            activeKey={activeTab}
            onChange={(key) => {
              const tab = tabs.find((t) => t.key === key);
              if (tab) handleTabClick(tab);
            }}
            tabs={tabs.map((tab) => ({
              key: tab.key,
              label: tab.label,
              icon: <span className="text-lg">{tab.icon}</span>,
            }))}
          />
        </div>
      </div>
      {/* Desktop: scrollable pill tab bar */}
      <div className="hidden md:block border-b border-slate-200 bg-white">
        <div className="max-w-5xl mx-auto px-4">
          <nav
            className="flex gap-2 overflow-x-auto py-3 scrollbar-hide"
            role="tablist"
            aria-label="Mentorship navigation"
          >
            {tabs.map((tab, index) => {
              const isActive = activeTab === tab.key;

              return (
                <button
                  key={tab.key}
                  onClick={() => handleTabClick(tab)}
                  role="tab"
                  aria-selected={isActive}
                  tabIndex={isActive ? 0 : -1}
                  onKeyDown={(event) => handleKeyDown(event, index)}
                  className={clsx(
                    'inline-flex items-center gap-1.5 rounded-full px-3 py-1.5 text-sm font-medium',
                    'transition-colors duration-150 whitespace-nowrap',
                    'focus:outline-none focus:ring-2 focus:ring-blue-400 focus:ring-offset-2',
                    'min-h-[44px] sm:min-h-[36px]',
                    isActive
                      ? 'bg-blue-600 text-white'
                      : 'bg-gray-100 text-gray-600 hover:bg-gray-200 active:bg-gray-300'
                  )}
                  aria-current={isActive ? 'page' : undefined}
                >
                  <span aria-hidden="true">{tab.icon}</span>
                  <span>{tab.label}</span>
                </button>
              );
            })}
          </nav>
        </div>
      </div>
    </>
  );
}
