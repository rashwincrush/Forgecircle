import React, { useEffect, useRef, useState, useCallback } from 'react';
import Logo from '../common/Logo';
import { Link, useLocation } from 'react-router-dom';
import logger from '../../utils/logger';
import {
  HomeIcon,
  UsersIcon,
  CalendarIcon,
  BriefcaseIcon,
  BookmarkIcon,
  AcademicCapIcon,
  ChatBubbleLeftRightIcon,
  CogIcon,
  UserGroupIcon,
  ShieldCheckIcon,
  ClipboardDocumentCheckIcon,
  ChartBarIcon,
  DocumentCheckIcon,
  XMarkIcon,
  HeartIcon,
  TicketIcon,
  RocketLaunchIcon,
  BuildingOffice2Icon,
  ChevronDoubleLeftIcon,
  ChevronDoubleRightIcon,
  UserPlusIcon,
} from '@heroicons/react/24/outline';
import { useAuth } from '../../contexts/AuthContext';
import { useMobileNav } from './MobileNavContext';
import { useFeatureFlags } from '../../hooks/usePayments';
import { TIER_GATES } from '../../hooks/useFeatureFlag';

const SIDEBAR_COLLAPSE_KEY = 'forgecircle_sidebar_collapsed';

const Navigation = () => {
  const location = useLocation();
  const { signOut, getUserRole, hasPermission, isAdmin, profile } = useAuth();

  // Collapsible sidebar state — persisted to localStorage
  const [isCollapsed, setIsCollapsed] = useState(() => {
    try {
      const stored = localStorage.getItem(SIDEBAR_COLLAPSE_KEY);
      return stored === 'true';
    } catch {
      return false;
    }
  });

  const toggleCollapse = useCallback(() => {
    setIsCollapsed(prev => {
      const next = !prev;
      try {
        localStorage.setItem(SIDEBAR_COLLAPSE_KEY, String(next));
      } catch {
        // localStorage may be unavailable
      }
      return next;
    });
  }, []);

  const isActive = (path) => {
    if (location.pathname === path || location.pathname.startsWith(path + '/')) return true;
    // Orphan route mappings for sidebar highlight
    if (path === '/jobs' && location.pathname === '/my-applications') return true;
    if (path === '/profile' && (
      location.pathname === '/profile' ||
      location.pathname.startsWith('/profile/') ||
      location.pathname === '/settings/notifications'
    )) return true;
    return false;
  };

  const { data: featureFlags } = useFeatureFlags();

  // Define all possible menu items with their required permissions and feature flags
  // Admin items live in primary nav (not bottom utility) for cleaner UX.
  const allMenuItems = [
    // ─── Primary Nav ───
    { path: '/dashboard', label: 'Dashboard', icon: HomeIcon, permission: 'access:dashboard', testId: 'nav-dashboard', flag: null },
    { path: '/directory', label: 'Alumni Directory', icon: UsersIcon, permission: 'view:alumni_directory', testId: 'nav-directory', flag: 'directory_enabled' },
    { path: '/events', label: 'Events', icon: CalendarIcon, permission: 'access:events', testId: 'nav-events', flag: 'events_enabled' },
    { path: '/alumni-giving', label: 'Alumni Giving', icon: HeartIcon, permission: 'access:profile_settings', testId: 'nav-alumni-giving', flag: 'alumni_giving_enabled' },
    { path: '/jobs', label: 'Job Portal', icon: BriefcaseIcon, permission: 'view:jobs', testId: 'nav-jobs', flag: 'jobs_enabled' },
    { path: '/mentorship', label: 'Mentorship', icon: AcademicCapIcon, permission: 'request:mentorship', testId: 'nav-mentorship', flag: 'mentorship_enabled' },
    { path: '/groups', label: 'Groups/Chapters', icon: UserGroupIcon, permission: 'access:groups', testId: 'nav-groups', flag: 'groups_enabled' },
    { path: '/news', label: 'News', icon: BookmarkIcon, permission: 'access:news', testId: 'nav-news', flag: 'news_enabled' },
    { path: '/messages', label: 'Messages', icon: ChatBubbleLeftRightIcon, permission: 'message:users', testId: 'nav-messages', flag: 'messaging_enabled' },
    // Placement Console items — visible to admin, super_admin, and placement_officer
    { path: '/admin/companies', label: 'Companies', icon: BuildingOffice2Icon, permission: 'manage:company_crm', testId: 'nav-admin-companies', flag: 'placements_enabled', placementOnly: true },
    { path: '/admin/placement-drives', label: 'Placement Drives', icon: RocketLaunchIcon, permission: 'manage:placement_drives', testId: 'nav-admin-placement-drives', flag: 'placements_enabled', placementOnly: true },
    // Admin Console items — primary nav, admin-only
    { path: '/admin/worklist', label: 'Worklist', icon: DocumentCheckIcon, permission: 'access:all', testId: 'nav-admin-worklist', flag: 'admin_console_enabled', adminOnly: true },
    { path: '/admin/invites', label: 'Invite Users', icon: UserPlusIcon, permission: 'access:all', testId: 'nav-admin-invites', flag: 'admin_console_enabled', adminOnly: true },
    { path: '/admin/settings', label: 'Admin Settings', icon: ShieldCheckIcon, permission: 'access:all', testId: 'nav-admin-settings', flag: 'admin_console_enabled', adminOnly: true },
    { path: '/admin/support', label: 'Bugs & Issues', icon: TicketIcon, permission: 'access:all', testId: 'nav-admin-support', flag: 'admin_console_enabled', adminOnly: true, superAdminOnly: true },
    { path: '/admin/messaging', label: 'Messaging Moderation', icon: ChatBubbleLeftRightIcon, permission: 'access:all', testId: 'nav-admin-messaging', flag: 'admin_console_enabled', adminOnly: true },
    { path: '/admin/alumni-giving', label: 'Giving & Contributions', icon: ClipboardDocumentCheckIcon, permission: 'access:all', testId: 'nav-admin-alumni-giving', flag: 'admin_console_enabled', adminOnly: true },
    { path: '/admin/outcomes', label: 'Outcome Evidence Center', icon: ChartBarIcon, permission: 'view:placement_reports', testId: 'nav-admin-outcomes', flag: 'outcome_evidence_center_enabled', placementOnly: true },
    // ─── Bottom Utility Nav ───
    { path: '/profile', label: 'Profile Settings', icon: CogIcon, permission: 'access:profile_settings', testId: 'nav-profile', flag: null, section: 'bottom' },
  ];

  const plan = profile?.plan || 'starter';
  const role = getUserRole();
  const isAdminLike = role === 'admin' || role === 'super_admin';
  const isPlacementStaff = role === 'admin' || role === 'super_admin' || role === 'placement_officer';

  // Filter menu items based on user's permissions, feature flags, and plan tier
  const getMenuItems = () => {
    return allMenuItems.filter(item => {
      if (role === 'employer' && (item.path === '/directory' || item.path === '/groups')) return false;
      if (item.path === '/alumni-giving' && !['alumni', 'admin', 'super_admin'].includes(role)) return false;

      // Plan tier check derived from TIER_GATES (admins and placement staff bypass for placement-only items)
      const requiredPlans = item.flag ? TIER_GATES[item.flag] : undefined;
      const canBypassPlanTier = isAdminLike || (item.placementOnly && isPlacementStaff);
      if (requiredPlans && !canBypassPlanTier && !requiredPlans.includes(plan)) {
        return false;
      }

      if (item.flag && !featureFlags?.[item.flag]) return false;
      if (item.adminOnly) {
        if (!isAdmin) return false;
        // superAdminOnly items require super_admin role
        if (item.superAdminOnly && role !== 'super_admin') return false;
      }
      if (item.placementOnly) {
        if (!isPlacementStaff) return false;
      }
      return hasPermission(item.permission);
    });
  };

  const handleLogout = async () => {
    try {
      await signOut();
    } catch (error) {
      logger.error('Error signing out:', error);
    }
  };

  const { open, setOpen } = useMobileNav();
  const panelRef = useRef(null);

  useEffect(() => {
    const onKey = (e) => {
      if (e.key === 'Escape') setOpen(false);
    };
    document.addEventListener('keydown', onKey);
    return () => document.removeEventListener('keydown', onKey);
  }, [setOpen]);

  return (
    <>
      {/* ─── Desktop Sidebar ───
           Linear Clean Pattern: subtle gray bg, minimal borders, dense nav items,
           subtle pill active state. Decoupled from main content via sticky + h-[100dvh].
      ─── */}
      <aside
        aria-label="Sidebar"
        className={`
          hidden md:flex md:flex-col
          md:bg-gray-50
          md:sticky md:top-0 md:h-[100dvh]
          transition-all duration-300 ease-in-out
          ${isCollapsed ? 'md:w-16' : 'md:w-60'}
        `}
      >
        <a
          href="#main-content"
          className="sr-only focus:not-sr-only focus:absolute focus:top-4 focus:left-4 focus:z-50 focus:px-4 focus:py-2 focus:bg-ocean-600 focus:text-white focus:rounded-lg focus:shadow-lg focus:ring-2 focus:ring-ocean-500 focus:ring-offset-2"
        >
          Skip to main content
        </a>

        {/* Logo */}
        <div className={`flex items-center justify-center transition-all duration-300 mb-2 ${isCollapsed ? 'py-3 px-2' : 'py-4 px-5'}`}>
          <Logo
            className={`object-contain transition-all duration-300 ${isCollapsed ? 'h-10 w-10' : 'h-14 w-auto'}`}
            alt="Forgecircle"
            showLabel={false}
          />
        </div>

        {/* Collapse Toggle — minimal, integrated */}
        <div className={`flex ${isCollapsed ? 'justify-center px-2' : 'justify-end px-3'} pb-1`}>
          <button
            type="button"
            onClick={toggleCollapse}
            aria-label={isCollapsed ? 'Expand sidebar' : 'Collapse sidebar'}
            aria-expanded={!isCollapsed}
            title={isCollapsed ? 'Expand sidebar' : 'Collapse sidebar'}
            className="flex items-center justify-center rounded-md text-gray-400 hover:text-gray-600 hover:bg-gray-200/60 transition-all duration-200 focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-ocean-500 focus-visible:ring-offset-2 w-7 h-7"
          >
            {isCollapsed ? (
              <ChevronDoubleRightIcon className="w-3.5 h-3.5" />
            ) : (
              <ChevronDoubleLeftIcon className="w-3.5 h-3.5" />
            )}
          </button>
        </div>

        {/* Main Nav — dense, scannable, scrollable */}
        <nav
          aria-label="Main navigation"
          data-testid="desktop-main-nav"
          className={`flex-1 overflow-y-auto space-y-0.5 transition-all duration-300 ${isCollapsed ? 'px-2 py-3' : 'px-3 py-2'}`}
        >
          {getMenuItems().filter(item => !item.section).map((item) => {
            const Icon = item.icon;
            return (
              <Link
                key={item.path}
                to={item.path}
                data-testid={item.testId}
                aria-current={isActive(item.path) ? 'page' : undefined}
                title={isCollapsed ? item.label : undefined}
                className={`
                  group flex items-center rounded-md transition-all duration-150 relative
                  focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-ocean-500 focus-visible:ring-offset-2
                  ${isCollapsed ? 'justify-center px-1.5 py-2' : 'px-2.5 py-[7px]'}
                  ${isActive(item.path)
                    ? 'nav-active'
                    : 'text-gray-600 hover:bg-gray-200/60 hover:text-gray-900'
                  }
                `}
              >
                <Icon className={`w-[18px] h-[18px] flex-shrink-0 transition-all duration-150 ${isCollapsed ? '' : 'mr-2.5'}`} />
                {!isCollapsed && (
                  <span className="text-[13px] font-medium whitespace-nowrap transition-all duration-200">
                    {item.label}
                  </span>
                )}
              </Link>
            );
          })}
        </nav>

        {/* Bottom Utility Section — pinned, subtle separator */}
        <div className={`border-t border-gray-200/60 transition-all duration-300 ${isCollapsed ? 'px-2 py-2' : 'px-3 py-2.5'}`}>
          {getMenuItems().filter(item => item.section === 'bottom').map((item) => {
            const Icon = item.icon;
            return (
              <Link
                key={item.path}
                to={item.path}
                data-testid={item.testId}
                aria-current={isActive(item.path) ? 'page' : undefined}
                title={isCollapsed ? item.label : undefined}
                className={`
                  group flex items-center rounded-md transition-all duration-150 relative mb-1
                  focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-ocean-500 focus-visible:ring-offset-2
                  ${isCollapsed ? 'justify-center px-1.5 py-2' : 'px-2.5 py-[7px]'}
                  ${isActive(item.path)
                    ? 'nav-active'
                    : 'text-gray-600 hover:bg-gray-200/60 hover:text-gray-900'
                  }
                `}
              >
                <Icon className={`w-[18px] h-[18px] flex-shrink-0 transition-all duration-150 ${isCollapsed ? '' : 'mr-2.5'}`} />
                {!isCollapsed && (
                  <span className="text-[13px] font-medium whitespace-nowrap transition-all duration-200">
                    {item.label}
                  </span>
                )}
              </Link>
            );
          })}
          <button
            onClick={handleLogout}
            data-testid="desktop-logout-button"
            title={isCollapsed ? 'Logout' : undefined}
            className={`
              w-full flex items-center text-[13px] font-medium text-gray-600 rounded-md hover:bg-gray-200/60 hover:text-gray-900 transition-all duration-150
              focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-ocean-500 focus-visible:ring-offset-2
              ${isCollapsed ? 'justify-center px-1.5 py-2' : 'px-2.5 py-[7px]'}
            `}
          >
            <svg className={`w-[18px] h-[18px] flex-shrink-0 transition-all duration-150 ${isCollapsed ? '' : 'mr-2.5'}`} fill="none" stroke="currentColor" viewBox="0 0 24 24">
              <path strokeLinecap="round" strokeLinejoin="round" strokeWidth={2} d="M17 16l4-4m0 0l-4-4m4 4H7m6 4v1a3 3 0 01-3 3H6a3 3 0 01-3-3V7a3 3 0 013-3h4a3 3 0 013 3v1" />
            </svg>
            {!isCollapsed && (
              <span className="whitespace-nowrap transition-all duration-200">
                Logout
              </span>
            )}
          </button>
        </div>
      </aside>

      <div
        id="mobile-nav"
        role="dialog"
        aria-modal="true"
        aria-hidden={!open}
        className={`fixed inset-0 z-50 md:hidden ${open ? '' : 'pointer-events-none'}`}
      >
        <div
          className={`absolute inset-0 bg-black/40 backdrop-blur-sm transition-opacity ${open ? 'opacity-100' : 'opacity-0'}`}
          onClick={() => setOpen(false)}
        />
        <div
          ref={panelRef}
          className={`absolute left-0 top-0 h-full w-80 max-w-[85%] bg-white shadow-xl border-r transform transition-transform ${open ? 'translate-x-0' : '-translate-x-full'}`}
        >
          <div className="h-14 flex items-center justify-between px-3 border-b">
            <span className="font-semibold">Menu</span>
            <button aria-label="Close menu" className="p-2.5 rounded-md hover:bg-gray-100 min-h-[44px] min-w-[44px] flex items-center justify-center tap-target" onClick={() => setOpen(false)}>
              <XMarkIcon className="h-6 w-6" />
            </button>
          </div>
          <div className="p-4 border-b flex justify-center">
            <Logo className="h-12 w-auto" alt="Forgecircle" />
          </div>
          <nav aria-label="Main navigation" data-testid="mobile-main-nav" className="flex-1 overflow-y-auto p-3 space-y-1">
            {getMenuItems().filter(item => !item.section).map((item) => {
              const Icon = item.icon;
              return (
                <Link
                  key={item.path}
                  to={item.path}
                  onClick={() => setOpen(false)}
                  aria-current={isActive(item.path) ? 'page' : undefined}
                  className={`block rounded-md px-3 py-2 min-h-[44px] ${isActive(item.path) ? 'bg-ocean-50 text-ocean-700' : 'hover:bg-gray-50'}`}
                >
                  <div className="flex items-center">
                    <Icon className="w-5 h-5 mr-3" />
                    <span>{item.label}</span>
                  </div>
                </Link>
              );
            })}
          </nav>
          <div className="p-4 border-t space-y-2">
            {getMenuItems().filter(item => item.section === 'bottom').map((item) => {
              const Icon = item.icon;
              return (
                <Link
                  key={item.path}
                  to={item.path}
                  data-testid={item.testId}
                  onClick={() => setOpen(false)}
                  aria-current={isActive(item.path) ? 'page' : undefined}
                  className={`block rounded-md px-3 py-2 min-h-[44px] ${isActive(item.path) ? 'bg-ocean-50 text-ocean-700' : 'hover:bg-gray-50'}`}
                >
                  <div className="flex items-center">
                    <Icon className="w-5 h-5 mr-3" />
                    <span>{item.label}</span>
                  </div>
                </Link>
              );
            })}
            <button
              onClick={() => { setOpen(false); handleLogout(); }}
              data-testid="mobile-logout-button"
              className="w-full flex items-center px-3 py-2 text-sm font-medium text-ocean-700 rounded-lg hover:bg-ocean-50 transition-all duration-200 min-h-[44px]"
            >
              <svg className="w-5 h-5 mr-3" fill="none" stroke="currentColor" viewBox="0 0 24 24">
                <path strokeLinecap="round" strokeLinejoin="round" strokeWidth={2} d="M17 16l4-4m0 0l-4-4m4 4H7m6 4v1a3 3 0 01-3 3H6a3 3 0 01-3-3V7a3 3 0 013-3h4a3 3 0 013 3v1" />
              </svg>
              Logout
            </button>
          </div>
        </div>
      </div>
    </>
  );
};

export default Navigation;
