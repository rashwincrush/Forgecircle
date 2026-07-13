import React, { useMemo } from 'react';
import { useSearchParams, useNavigate } from 'react-router-dom';
import { useMentorshipRoleContext } from '../../hooks/useMentorshipRoleContext';
import { useFeatureFlag } from '../../hooks/useFeatureFlag.js';
import { useAuth } from '../../contexts/AuthContext.js';
import clsx from 'clsx';
import MobileTabSheet from '../common/MobileTabSheet';
import {
  HomeIcon,
  MagnifyingGlassIcon,
  UserGroupIcon,
  EnvelopeIcon,
  CalendarDaysIcon,
  Cog6ToothIcon,
  ShieldCheckIcon,
} from '@heroicons/react/24/outline';

/**
 * FC-UI-11: Role-aware tab navigation for mentorship module.
 *
 * Locked tab structure:
 *   Home | Discover | My Mentorship | Requests | Sessions | Mentorship Profile | Mentorship Administration
 *
 * Tab visibility by role/capability:
 *   Student (mentee only):     Home, Discover, My Mentorship, Requests, Sessions, Profile
 *   Alumni (mentor only):      Home, Discover, My Mentorship, Requests, Sessions, Profile
 *   Alumni/Admin (dual):       Home, Discover, My Mentorship, Requests, Sessions, Profile
 *   Admin/Super Admin:         Home, Discover, My Mentorship, Requests, Sessions, Profile, Administration
 *
 * Uses query params (?tab=...) instead of separate routes.
 */
export default function MentorshipTabs() {
  const [searchParams] = useSearchParams();
  const navigate = useNavigate();
  const roleContext = useMentorshipRoleContext();
  const mentorshipEnabled = useFeatureFlag('mentorship_enabled');
  const { getUserRole } = useAuth();
  const userRole = getUserRole();
  const isAdmin = userRole === 'admin' || userRole === 'super_admin';

  const tabParam = searchParams.get('tab');

  // Build role-aware tab configuration
  const tabs = useMemo(() => {
    const { isMenteeApproved, hasMentorProfile, isStudent, mentorStatus } = roleContext;
    const isApprovedMentor = hasMentorProfile && mentorStatus === 'approved';
    const isPendingMentor = hasMentorProfile && mentorStatus && mentorStatus !== 'approved';

    const allTabs = [];

    // ─── Home (all roles) ───
    allTabs.push({ key: 'home', label: 'Home', icon: HomeIcon });

    // ─── Discover (all roles — browse mentors) ───
    // Students and mentee-capable users can browse mentors.
    // Pending/rejected mentors can still browse (read-only).
    if (isMenteeApproved || isStudent || !hasMentorProfile) {
      allTabs.push({ key: 'discover', label: 'Discover', icon: MagnifyingGlassIcon });
    }

    // ─── My Mentorship (all roles with active or past relationships) ───
    // Consolidates "My Mentors" (mentee view) and "My Mentees" (mentor view)
    if (isMenteeApproved || isApprovedMentor) {
      allTabs.push({ key: 'my-mentorship', label: 'My Mentorship', icon: UserGroupIcon });
    }

    // ─── Requests (all roles) ───
    // Sub-tab defaults: sent for mentee-only, received for mentor-only, both for dual
    if (isMenteeApproved || isApprovedMentor || isPendingMentor) {
      const reqTab = { key: 'requests', label: 'Requests', icon: EnvelopeIcon };
      if (isApprovedMentor && !isMenteeApproved) {
        reqTab.sub = 'received';
      } else if (isMenteeApproved && !isApprovedMentor) {
        reqTab.sub = 'sent';
      }
      allTabs.push(reqTab);
    }

    // ─── Sessions (all roles) ───
    allTabs.push({ key: 'sessions', label: 'Sessions', icon: CalendarDaysIcon });

    // ─── Mentorship Profile (all roles) ───
    // Students: mentee profile only. Alumni/Admin: mentee + mentor profile.
    allTabs.push({ key: 'profile', label: 'Mentorship Profile', icon: Cog6ToothIcon });

    // ─── Mentorship Administration (admin/super_admin only) ───
    if (isAdmin) {
      allTabs.push({ key: 'admin', label: 'Mentorship Administration', icon: ShieldCheckIcon });
    }

    return allTabs;
  }, [roleContext, isAdmin]);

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
      return hasPendingRequests ? 'requests' : 'my-mentorship';
    }

    if (hasMentorProfile && !isMenteeApproved) {
      return 'my-mentorship';
    }

    if (isMenteeApproved && !hasMentorProfile) {
      const hasActiveMentors = menteeActiveCount && menteeActiveCount > 0;
      const hasSentRequests = menteeRequestsSentCount && menteeRequestsSentCount > 0;
      return hasActiveMentors || hasSentRequests ? 'my-mentorship' : 'discover';
    }

    return 'home';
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
              icon: <tab.icon className="w-5 h-5" />,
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
              const Icon = tab.icon;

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
                      ? 'bg-ocean-600 text-white'
                      : 'bg-gray-100 text-gray-600 hover:bg-gray-200 active:bg-gray-300'
                  )}
                  aria-current={isActive ? 'page' : undefined}
                >
                  <Icon className="w-4 h-4" />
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
