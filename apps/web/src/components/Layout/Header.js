import React, { useState, useRef, useEffect, useCallback } from 'react';
import { useTranslation } from 'react-i18next';
import { Link, useNavigate, useLocation } from 'react-router-dom';
import { useAuth } from '../../contexts/AuthContext';
import Bell from '../Notifications/Bell';
import MessagesPopover from './MessagesPopover';
import { useCurrentUserIdentity } from '../../hooks/useCurrentUser';
import {
  Bars3Icon,
  XMarkIcon,
  EyeIcon,
  PlusIcon,
  BriefcaseIcon,
  UserGroupIcon,
  RocketLaunchIcon
} from '@heroicons/react/24/outline';
import { useMobileNav } from './MobileNavContext';
import { getEffectiveRole } from '../../utils/roleRouting';
import { isEmployer } from '../../utils/roleIdentity';
import { getMfaAal } from '../../api/auth';
import { endImpersonation } from '../../api/admin';
import { toast } from 'react-hot-toast';
import '../Auth/authV2.css';

/**
 * RoleQuickAction - Provides role-specific quick action buttons in the header
 * Each role gets a primary CTA that matches their main workflow goal
 */
const RoleQuickAction = ({ userRole }) => {
  const { t } = useTranslation();
  const navigate = useNavigate();
  const { isBlocked, isReadOnlyAccount } = useAuth();

  // Hide quick actions for blocked or read-only users
  if (isBlocked || isReadOnlyAccount) return null;

  // Define role-specific quick actions
  // RC-10 fix (2026-08-02): Added canonical platform role entries (platform_owner,
  // platform_admin, institute_owner) so they get appropriate quick actions.
  // Legacy platform_owner alias kept for backward compatibility.
  const quickActions = {
    employer: {
      icon: PlusIcon,
      label: t('header.postJob'),
      ariaLabel: t('header.postJobAria'),
      onClick: () => navigate('/jobs/post'),
      show: true
    },
    alumni: {
      icon: UserGroupIcon,
      label: t('header.mentor'),
      ariaLabel: t('header.mentorAria'),
      onClick: () => navigate('/mentorship'),
      show: false // Hidden by default, can be enabled
    },
    student: {
      icon: BriefcaseIcon,
      label: t('header.findJobs'),
      ariaLabel: t('header.findJobsAria'),
      onClick: () => navigate('/jobs'),
      show: false // Hidden by default to reduce clutter
    },
    // Platform roles — canonical entries
    platform_owner: {
      icon: PlusIcon,
      label: 'Create Institution',
      ariaLabel: 'Create new institution',
      onClick: () => navigate('/platform/tenants/new'),
      show: true
    },
    platform_admin: {
      icon: PlusIcon,
      label: 'Create Institution',
      ariaLabel: 'Create new institution',
      onClick: () => navigate('/platform/tenants/new'),
      show: true
    },
    implementation_officer: {
      icon: PlusIcon,
      label: 'Create Institution',
      ariaLabel: 'Create new institution',
      onClick: () => navigate('/platform/tenants/new'),
      show: true
    },
    // Tenant admin roles
    institute_owner: {
      icon: PlusIcon,
      label: t('header.invite'),
      ariaLabel: t('header.inviteAria'),
      onClick: () => navigate('/admin/invites'),
      show: true
    },
    institute_admin: {
      icon: PlusIcon,
      label: t('header.invite'),
      ariaLabel: t('header.inviteAria'),
      onClick: () => navigate('/admin/invites'),
      show: true
    },
    admin: {
      icon: PlusIcon,
      label: t('header.invite'),
      ariaLabel: t('header.inviteAria'),
      onClick: () => navigate('/admin/invites'),
      show: true
    },
    placement_officer: {
      icon: RocketLaunchIcon,
      label: t('header.newDrive'),
      ariaLabel: t('header.newDriveAria'),
      onClick: () => navigate('/placement-staff/drives/new'),
      show: true
    }
  };

  const action = quickActions[getEffectiveRole(userRole) || userRole];

  // Don't render if no action defined or explicitly hidden
  if (!action || !action.show) return null;

  const Icon = action.icon;

  return (
    <button
      onClick={action.onClick}
      aria-label={action.ariaLabel}
      className="hidden sm:flex items-center gap-1.5 px-3 py-1.5 rounded-lg text-xs font-medium bg-[var(--fc-primary)] hover:bg-[var(--fc-primary-hover)] text-white transition-colors focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-offset-2 focus-visible:ring-[var(--fc-primary)]"
    >
      <Icon className="w-4 h-4" />
      <span>{action.label}</span>
    </button>
  );
};

// P2-SEC: 2FA visual indicator — shows shield icon when MFA is enabled
const TwoFactorIndicator = ({ user }) => {
  const { t } = useTranslation();
  const [hasMfa, setHasMfa] = useState(false);
  useEffect(() => {
    if (!user) return;
    // Check auth assurance level (aal2 = MFA enabled)
    const checkMfa = async () => {
      try {
        const data = await getMfaAal();
        if (data && data.currentLevel === 'aal2') setHasMfa(true);
      } catch { /* ignore — fail silently */ }
    };
    checkMfa();
  }, [user]);
  if (!hasMfa) return null;
  return (
    <span
      className="inline-flex items-center ml-1 align-middle"
      title={t('header.twoFactorEnabled')}
      aria-label={t('header.twoFactorEnabledAria')}
      role="img"
    >
      <svg className="w-3.5 h-3.5" style={{ color: 'var(--fc-success)' }} fill="currentColor" viewBox="0 0 20 20" aria-hidden="true">
        <path fillRule="evenodd" d="M2.5 4A2.5 2.5 0 002 6.5v7A2.5 2.5 0 004.5 16h11a2.5 2.5 0 002.5-2.5v-7A2.5 2.5 0 0015.5 4h-13zm5.5 3a2 2 0 100 4 2 2 0 000-4z" clipRule="evenodd" />
      </svg>
    </span>
  );
};

const Header = ({ user }) => {
  const { t } = useTranslation();
  const { user: authUserFromContext, profile: profileFromContext, signOut, role: userRole, hasPermission } = useAuth();
  const { name: displayName, avatarUrl, isLoading } = useCurrentUserIdentity();
  const location = useLocation();
  // Stable user reference - use props first, then context
  const currentUser = user || profileFromContext || authUserFromContext;
  // Stable avatar URL - only update when avatarUrl changes, not on every render
  const avatarSrc = avatarUrl || '/default-avatar.svg';
  const navigate = useNavigate();
  const [showUserMenu, setShowUserMenu] = useState(false);
  const [isLoggingOut, setIsLoggingOut] = useState(false);
  const userMenuRef = useRef(null);
  const userButtonRef = useRef(null);
  const firstMenuItemRef = useRef(null);
  const lastMenuItemRef = useRef(null);
  const { open: isNavOpen, setOpen: setNavOpen } = useMobileNav();

  // Close menu on route change
  useEffect(() => {
    setShowUserMenu(false);
  }, [location.pathname]);

  // Close popover when clicking outside + Escape key + Focus trap
  useEffect(() => {
    if (!showUserMenu) return;

    const handleClickOutside = (event) => {
      if (userMenuRef.current && !userMenuRef.current.contains(event.target)) {
        setShowUserMenu(false);
      }
    };

    const handleEscape = (event) => {
      if (event.key === 'Escape') {
        setShowUserMenu(false);
        userButtonRef.current?.focus();
      }
    };

    const handleTab = (event) => {
      if (event.key !== 'Tab' || !showUserMenu) return;

      const focusableElements = userMenuRef.current?.querySelectorAll(
        'button, [href], input, select, textarea, [tabindex]:not([tabindex="-1"])'
      );
      if (!focusableElements?.length) return;

      const firstElement = focusableElements[0];
      const lastElement = focusableElements[focusableElements.length - 1];

      if (event.shiftKey && document.activeElement === firstElement) {
        event.preventDefault();
        lastElement.focus();
      } else if (!event.shiftKey && document.activeElement === lastElement) {
        event.preventDefault();
        firstElement.focus();
      }
    };

    document.addEventListener('mousedown', handleClickOutside);
    document.addEventListener('keydown', handleEscape);
    document.addEventListener('keydown', handleTab);

    // Focus first menu item when opened
    setTimeout(() => firstMenuItemRef.current?.focus(), 0);

    return () => {
      document.removeEventListener('mousedown', handleClickOutside);
      document.removeEventListener('keydown', handleEscape);
      document.removeEventListener('keydown', handleTab);
    };
  }, [showUserMenu]);

  const handleLogout = useCallback(async () => {
    setIsLoggingOut(true);
    setShowUserMenu(false);
    try {
      await signOut();
      navigate('/logged-out');
    } catch (err) {
      toast.error(t('header.failedSignOut'));
      setIsLoggingOut(false);
    }
  }, [signOut, navigate, t]);

  // Resolve a stable role label from the normalized userRole (canonical role).
  // RC-10 fix (2026-08-02): Added canonical platform and tenant role labels.
  const resolvedRoleLabel =
    {
      platform_owner: 'Platform Owner',
      platform_admin: 'Platform Admin',
      customer_success_manager: 'CSM',
      account_manager: 'Account Manager',
      implementation_officer: 'Implementation',
      platform_support: 'Support',
      institute_owner: t('roles.instituteOwner') || 'Institute Owner',
      institute_admin: t('roles.instituteAdmin') || 'Institute Admin',
      admin: t('roles.admin'),
      employer: t('roles.employer'),
      student: t('roles.student'),
      alumni: t('roles.alumni'),
      placement_officer: t('roles.placementOfficer'),
    }[getEffectiveRole(userRole) || userRole] || '\u00A0'; // Non-breaking space to prevent layout collapse

  return (
    <>
      {/* GAP 5 FIX: Impersonation Banner */}
      <ImpersonationBanner />

      <header role="banner" className="app-v2-header">
        <div className="app-v2-header-left">
          {/* Mobile Nav Toggle */}
          <button
            type="button"
            aria-label={isNavOpen ? t('header.closeNavigation') : t('header.openNavigation')}
            aria-controls="mobile-nav"
            aria-expanded={isNavOpen}
            onClick={() => setNavOpen(prev => !prev)}
            className="app-v2-header-mobile-toggle"
          >
            {isNavOpen ? <XMarkIcon className="h-5 w-5" /> : <Bars3Icon className="h-5 w-5" />}
          </button>
        </div>

        {/* Right Section */}
        <div className="app-v2-header-right">
          {/* Role-specific Quick Action */}
          <RoleQuickAction userRole={userRole} />

          {/* Messages (header entry point per navigation law)
              RC-8 fix (2026-08-02): Gate behind messaging.send permission.
              Platform roles (platform_owner, platform_admin, CSM, AM, IO, platform_support)
              and institute_owner do NOT have this permission and should not see DMs. */}
          {hasPermission('messaging.send') && <MessagesPopover />}

          {/* Notifications
              RC-9 fix (2026-08-02): Gate behind notifications.access permission.
              Only roles with this permission (admin, institute_admin) see the bell.
              Other roles can still access /settings/notifications from the user menu. */}
          {hasPermission('notifications.access') && <Bell />}

          {/* User Menu */}
          <div ref={userMenuRef}>
            <div className="relative">
              <button
                ref={userButtonRef}
                onClick={() => setShowUserMenu(prev => !prev)}
                aria-expanded={showUserMenu}
                aria-haspopup="menu"
                aria-label={`${displayName} ${t('header.userMenu')}`}
                className="app-v2-header-user"
                disabled={isLoggingOut}
              >
                <div className="text-right">
                  <div className="app-v2-header-user-name">
                    {isLoading ? '…' : displayName}
                    {/* P2-SEC: 2FA visual indicator — shows shield icon when MFA is enabled */}
                    <TwoFactorIndicator user={authUserFromContext} />
                  </div>
                  <div className="app-v2-header-user-role">{resolvedRoleLabel}</div>
                </div>
                {isLoading || isLoggingOut ? (
                  <div className="app-v2-header-avatar flex items-center justify-center">
                    <div className="spinner spinner-sm" />
                  </div>
                ) : (
                  <img
                    src={avatarSrc}
                    alt={`${displayName || 'User'} avatar`}
                    className="app-v2-header-avatar"
                    onError={(e) => {
                      e.target.onerror = null;
                      e.target.src = '/default-avatar.svg';
                    }}
                  />
                )}
              </button>

              {/* Dropdown Menu */}
              {showUserMenu && (
                <div
                  className="absolute right-0 top-full mt-1 w-56 max-w-[90vw] rounded-md shadow-lg z-50 border"
                  style={{ background: 'var(--fc-surface)', borderColor: 'var(--fc-border)' }}
                  role="menu"
                  aria-label={t('header.userMenu')}
                  onKeyDown={(e) => {
                    if (e.key === 'Escape') {
                      e.preventDefault();
                      setShowUserMenu(false);
                      userButtonRef.current?.focus();
                    }
                  }}
                >
                  <div className="py-1">
                    <div className="px-4 py-3 border-b" role="none" style={{ borderColor: 'var(--fc-border)' }}>
                      <p className="text-sm font-semibold truncate" style={{ color: 'var(--fc-text-heading)' }}>{isLoading ? '…' : displayName}</p>
                      <p className="text-xs truncate" style={{ color: 'var(--fc-text-muted)' }}>{currentUser?.email || t('header.noEmail')}</p>
                      <p className="text-xs mt-1 font-medium" style={{ color: 'var(--fc-primary)' }}>
                        {resolvedRoleLabel}
                      </p>
                    </div>
                    <Link
                      ref={firstMenuItemRef}
                      to="/profile"
                      className="block w-full text-left px-4 py-2 text-sm min-h-[44px] flex items-center focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-inset focus-visible:ring-[var(--fc-primary)]"
                      style={{ color: 'var(--fc-text-body)' }}
                      onMouseEnter={(e) => { e.currentTarget.style.background = 'var(--fc-surface-soft)'; }}
                      onMouseLeave={(e) => { e.currentTarget.style.background = 'transparent'; }}
                      onClick={() => setShowUserMenu(false)}
                      role="menuitem"
                      tabIndex={-1}
                    >
                      {t('header.yourProfile')}
                    </Link>
                    {isEmployer(userRole) && (
                      <Link
                        to="/company"
                        className="block w-full text-left px-4 py-2 text-sm min-h-[44px] flex items-center focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-inset focus-visible:ring-[var(--fc-primary)]"
                        style={{ color: 'var(--fc-text-body)' }}
                        onMouseEnter={(e) => { e.currentTarget.style.background = 'var(--fc-surface-soft)'; }}
                        onMouseLeave={(e) => { e.currentTarget.style.background = 'transparent'; }}
                        onClick={() => setShowUserMenu(false)}
                        role="menuitem"
                        tabIndex={-1}
                      >
                        {t('header.companyDetails')}
                      </Link>
                    )}
                    <Link
                      to="/profile/security"
                      className="block w-full text-left px-4 py-2 text-sm min-h-[44px] flex items-center focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-inset focus-visible:ring-[var(--fc-primary)]"
                      style={{ color: 'var(--fc-text-body)' }}
                      onMouseEnter={(e) => { e.currentTarget.style.background = 'var(--fc-surface-soft)'; }}
                      onMouseLeave={(e) => { e.currentTarget.style.background = 'transparent'; }}
                      onClick={() => setShowUserMenu(false)}
                      role="menuitem"
                      tabIndex={-1}
                    >
                      {t('settings.security')}
                    </Link>
                    <Link
                      to="/settings/notifications"
                      className="block w-full text-left px-4 py-2 text-sm min-h-[44px] flex items-center focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-inset focus-visible:ring-[var(--fc-primary)]"
                      style={{ color: 'var(--fc-text-body)' }}
                      onMouseEnter={(e) => { e.currentTarget.style.background = 'var(--fc-surface-soft)'; }}
                      onMouseLeave={(e) => { e.currentTarget.style.background = 'transparent'; }}
                      onClick={() => setShowUserMenu(false)}
                      role="menuitem"
                      tabIndex={-1}
                    >
                      {t('notifications.title')}
                    </Link>
                    <div className="border-t my-1" role="separator" style={{ borderColor: 'var(--fc-border)' }}></div>
                    <Link
                      to="/help"
                      className="block w-full text-left px-4 py-2 text-sm min-h-[44px] flex items-center focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-inset focus-visible:ring-[var(--fc-primary)]"
                      style={{ color: 'var(--fc-text-body)' }}
                      onMouseEnter={(e) => { e.currentTarget.style.background = 'var(--fc-surface-soft)'; }}
                      onMouseLeave={(e) => { e.currentTarget.style.background = 'transparent'; }}
                      onClick={() => setShowUserMenu(false)}
                      role="menuitem"
                      tabIndex={-1}
                    >
                      {t('header.helpCenter')}
                    </Link>
                    <Link
                      to="/contact"
                      className="block w-full text-left px-4 py-2 text-sm min-h-[44px] flex items-center focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-inset focus-visible:ring-[var(--fc-primary)]"
                      style={{ color: 'var(--fc-text-body)' }}
                      onMouseEnter={(e) => { e.currentTarget.style.background = 'var(--fc-surface-soft)'; }}
                      onMouseLeave={(e) => { e.currentTarget.style.background = 'transparent'; }}
                      onClick={() => setShowUserMenu(false)}
                      role="menuitem"
                      tabIndex={-1}
                    >
                      {t('header.contactUs')}
                    </Link>
                    <div className="border-t my-1" role="separator" style={{ borderColor: 'var(--fc-border)' }}></div>
                    <button
                      ref={lastMenuItemRef}
                      onClick={handleLogout}
                      disabled={isLoggingOut}
                      className="block w-full text-left px-4 py-2 text-sm min-h-[44px] focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-inset focus-visible:ring-[var(--fc-primary)] disabled:opacity-50 disabled:cursor-not-allowed"
                      style={{ color: 'var(--fc-error)' }}
                      onMouseEnter={(e) => { e.currentTarget.style.background = 'var(--fc-error-soft)'; }}
                      onMouseLeave={(e) => { e.currentTarget.style.background = 'transparent'; }}
                      role="menuitem"
                      tabIndex={-1}
                    >
                      {isLoggingOut ? t('header.signingOut') : t('header.signOut')}
                    </button>
                  </div>
                </div>
              )}
            </div>
          </div>
        </div>
      </header>
    </>
  );
};

// GAP 5 FIX: ImpersonationBanner component
// P1-SEC: Moved from localStorage to sessionStorage (cleared on tab close, less exposed to XSS)
const ImpersonationBanner = () => {
  const { t } = useTranslation();
  const [impersonationData, setImpersonationData] = useState(null);

  useEffect(() => {
    // P1-SEC: Use sessionStorage instead of localStorage for impersonation data
    const stored = sessionStorage.getItem('impersonation_data');
    if (stored) {
      try {
        const data = JSON.parse(stored);
        // Check if expired
        if (new Date(data.expiresAt) > new Date()) {
          setImpersonationData(data);
        } else {
          // Clear expired data
          sessionStorage.removeItem('impersonation_data');
        }
      } catch (e) {
        sessionStorage.removeItem('impersonation_data');
      }
    }
  }, []);

  const handleEndImpersonation = async () => {
    if (!impersonationData?.sessionToken) return;

    try {
      // Call end_impersonation RPC
      await endImpersonation(impersonationData.sessionToken);

      // Clear impersonation data
      sessionStorage.removeItem('impersonation_data');

      toast.success(t('header.impersonationEnded'));

      // Reload to restore admin session
      window.location.href = '/admin/users';
    } catch (err) {
      toast.error(t('header.failedEndImpersonation', { error: err.message }));
    }
  };

  if (!impersonationData) return null;

  const timeRemaining = new Date(impersonationData.expiresAt) - new Date();
  const minutesRemaining = Math.floor(timeRemaining / 60000);

  return (
    <div className="bg-slate-400 text-slate-950 px-4 py-2 text-sm border-b border-slate-500">
      <div className="max-w-7xl mx-auto flex items-center justify-between">
        <div className="flex items-center gap-2">
          <EyeIcon className="h-5 w-5 flex-shrink-0" />
          <span className="font-semibold">
            {t('header.impersonating', { name: impersonationData.targetName || t('header.user') })}
          </span>
          <span className="text-slate-900/80 hidden sm:inline">
            {t('header.sessionExpiresIn', { minutes: minutesRemaining })}
          </span>
        </div>
        <div className="flex items-center gap-3">
          <span className="text-xs bg-slate-600/20 px-2 py-0.5 rounded font-medium">
            {t('header.viewOnlyMode')}
          </span>
          <button
            onClick={handleEndImpersonation}
            className="bg-slate-800 hover:bg-slate-900 text-white px-3 py-1 rounded text-xs font-medium transition-colors focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-slate-600 focus-visible:ring-offset-2"
          >
            {t('header.endSession')}
          </button>
        </div>
      </div>
    </div>
  );
};

export default Header;
