import React, { useState, useRef, useEffect, useCallback } from 'react';
import { Link, useNavigate, useLocation } from 'react-router-dom';
import { useAuth } from '../../contexts/AuthContext';
import Bell from '../Notifications/Bell';
import { useCurrentUserIdentity } from '../../hooks/useCurrentUser';
import { 
  Bars3Icon,
  XMarkIcon,
  EyeIcon,
  PlusIcon,
  BriefcaseIcon,
  UserGroupIcon,
  ShieldCheckIcon,
  AcademicCapIcon
} from '@heroicons/react/24/outline';
import { useMobileNav } from './MobileNavContext';
import { supabase } from '../../utils/supabase';
import { toast } from 'react-hot-toast';
import { PRODUCT_TAGLINE } from '../../constants/branding';

/**
 * RoleQuickAction - Provides role-specific quick action buttons in the header
 * Each role gets a primary CTA that matches their main workflow goal
 */
const RoleQuickAction = ({ userRole }) => {
  const navigate = useNavigate();

  // Define role-specific quick actions
  const quickActions = {
    employer: {
      icon: PlusIcon,
      label: 'Post Job',
      ariaLabel: 'Post a new job',
      onClick: () => navigate('/jobs/post'),
      className: 'bg-blue-600 hover:bg-blue-700 text-white',
      show: true
    },
    admin: {
      icon: ShieldCheckIcon,
      label: 'Admin',
      ariaLabel: 'Go to admin settings',
      onClick: () => navigate('/admin/settings'),
      className: 'bg-purple-600 hover:bg-purple-700 text-white',
      show: true
    },
    super_admin: {
      icon: ShieldCheckIcon,
      label: 'Admin',
      ariaLabel: 'Go to admin settings',
      onClick: () => navigate('/admin/settings'),
      className: 'bg-purple-600 hover:bg-purple-700 text-white',
      show: true
    },
    alumni: {
      icon: UserGroupIcon,
      label: 'Mentor',
      ariaLabel: 'Become a mentor or view mentees',
      onClick: () => navigate('/mentorship'),
      className: 'bg-green-600 hover:bg-green-700 text-white',
      show: false // Hidden by default, can be enabled
    },
    student: {
      icon: BriefcaseIcon,
      label: 'Find Jobs',
      ariaLabel: 'Browse available jobs',
      onClick: () => navigate('/jobs'),
      className: 'bg-ocean-600 hover:bg-ocean-700 text-white',
      show: false // Hidden by default to reduce clutter
    }
  };

  const action = quickActions[userRole];

  // Don't render if no action defined or explicitly hidden
  if (!action || !action.show) return null;

  const Icon = action.icon;

  return (
    <button
      onClick={action.onClick}
      aria-label={action.ariaLabel}
      className={`
        hidden sm:flex items-center gap-1.5 px-3 py-1.5 rounded-lg text-xs font-medium
        transition-colors focus-visible:outline-none focus-visible:ring-2 
        focus-visible:ring-offset-2 focus-visible:ring-ocean-500
        ${action.className}
      `}
    >
      <Icon className="w-4 h-4" />
      <span>{action.label}</span>
    </button>
  );
};

const Header = ({ user }) => {
  const { user: authUserFromContext, profile: profileFromContext, signOut, role: userRole } = useAuth();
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
      navigate('/login');
    } catch (err) {
      toast.error('Failed to sign out. Please try again.');
      setIsLoggingOut(false);
    }
  }, [signOut, navigate]);

  // Resolve a stable role label from the normalized userRole
  // Uses space character instead of empty string to prevent layout shift
  const resolvedRoleLabel =
    userRole === 'super_admin'
      ? 'Super Admin'
      : userRole === 'admin'
      ? 'Administrator'
      : userRole === 'employer'
      ? 'Employer'
      : userRole === 'student'
      ? 'Student'
      : userRole === 'alumni'
      ? 'Alumni'
      : '\u00A0'; // Non-breaking space to prevent layout collapse

  return (
    <>
      {/* GAP 5 FIX: Impersonation Banner */}
      <ImpersonationBanner />
      
    <header role="banner" className="bg-white px-4 sm:px-6 py-3 sm:py-4">
      <div className="flex items-center justify-between space-x-4 sm:space-x-6">
        {/* Mobile Nav Toggle */}
        <button
          type="button"
          aria-label={isNavOpen ? 'Close navigation menu' : 'Open navigation menu'}
          aria-controls="mobile-nav"
          aria-expanded={isNavOpen}
          onClick={() => setNavOpen(prev => !prev)}
          className="md:hidden p-2 rounded-lg hover:bg-gray-100 focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-ocean-500 focus-visible:ring-offset-2"
        >
          {isNavOpen ? <XMarkIcon className="h-6 w-6" /> : <Bars3Icon className="h-6 w-6" />}
        </button>

        {/* Tagline - Centered */}
        <div className="hidden sm:flex flex-1 justify-center px-4">
          <span className="text-xl font-semibold text-ocean-700" role="doc-subtitle">
            {PRODUCT_TAGLINE}
          </span>
        </div>

        {/* Right Section */}
        <div className="flex items-center space-x-2 sm:space-x-4">

          {/* Notifications */}
          <Bell />

          {/* User Menu */}
          <div ref={userMenuRef}>
            <div className="flex flex-col items-end gap-1">
              {/* User Button Container with Dropdown */}
              <div className="relative">
                <button
                  ref={userButtonRef}
                  onClick={() => setShowUserMenu(prev => !prev)}
                  aria-expanded={showUserMenu}
                  aria-haspopup="menu"
                  aria-label={`${displayName} - ${resolvedRoleLabel} menu`}
                  className="flex items-center space-x-3 focus:outline-none focus-visible:ring-2 focus-visible:ring-ocean-500 focus-visible:ring-offset-2 p-2 rounded-lg hover:bg-gray-100 min-h-[44px] disabled:opacity-50"
                  disabled={isLoggingOut}
                >
                  <div className="text-right">
                    <p className="text-sm font-medium text-gray-900">{isLoading ? '…' : displayName}</p>
                    <p className="text-xs text-ocean-600">
                      {resolvedRoleLabel}
                    </p>
                  </div>
                  {isLoading || isLoggingOut ? (
                    <div className="w-12 h-12 rounded-full bg-gray-200 flex items-center justify-center" aria-hidden="true">
                      <div className="spinner spinner-sm" />
                    </div>
                  ) : (
                    <img 
                      src={avatarSrc}
                      alt="" // Empty alt - name already displayed in button label
                      className="w-12 h-12 rounded-full object-cover"
                      onError={(e) => {
                        e.target.onerror = null;
                        e.target.src = '/default-avatar.svg';
                      }}
                    />
                  )}
                </button>

                {/* Dropdown Menu - positioned right below the user button */}
                {showUserMenu && (
                  <div 
                    className="absolute right-0 top-full mt-1 w-56 bg-white rounded-md shadow-lg z-50 border border-gray-200" 
                    role="menu" 
                    aria-label="User menu"
                    onKeyDown={(e) => {
                      if (e.key === 'Escape') {
                        e.preventDefault();
                        setShowUserMenu(false);
                        userButtonRef.current?.focus();
                      }
                    }}
                  >
                <div className="py-1">
                  <div className="px-4 py-3 border-b border-gray-200" role="none">
                    <p className="text-sm font-semibold text-gray-900 truncate">{isLoading ? '…' : displayName}</p>
                    <p className="text-xs text-gray-500 truncate">{currentUser?.email || 'No email provided'}</p>
                    <p className="text-xs text-ocean-600 mt-1 font-medium">
                      {resolvedRoleLabel}
                    </p>
                  </div>
                  <Link
                    ref={firstMenuItemRef}
                    to="/profile"
                    className="block w-full text-left px-4 py-2 text-sm text-gray-700 hover:bg-gray-100 min-h-[44px] flex items-center focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-inset focus-visible:ring-ocean-500"
                    onClick={() => setShowUserMenu(false)}
                    role="menuitem"
                    tabIndex={-1}
                  >
                    Your Profile
                  </Link>
                  <div className="border-t border-gray-200 my-1" role="separator"></div>
                  <button
                    ref={lastMenuItemRef}
                    onClick={handleLogout}
                    disabled={isLoggingOut}
                    className="block w-full text-left px-4 py-2 text-sm text-red-600 hover:bg-red-50 min-h-[44px] focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-inset focus-visible:ring-ocean-500 disabled:opacity-50 disabled:cursor-not-allowed"
                    role="menuitem"
                    tabIndex={-1}
                  >
                    {isLoggingOut ? 'Signing out...' : 'Sign out'}
                  </button>
                </div>
              </div>
            )}
            
            {/* Close relative container for user button */}
          </div>
            
          {/* Role-specific Quick Action - Below User Info */}
          <RoleQuickAction userRole={userRole} />
        </div>
      </div>
    </div>
    </div>
    
    {/* Close Right Section */}
    </header>
    </>
  );
};

// GAP 5 FIX: ImpersonationBanner component
const ImpersonationBanner = () => {
  const [impersonationData, setImpersonationData] = useState(null);
  const navigate = useNavigate();

  useEffect(() => {
    // Check for impersonation data in localStorage
    const stored = localStorage.getItem('impersonation_data');
    if (stored) {
      try {
        const data = JSON.parse(stored);
        // Check if expired
        if (new Date(data.expiresAt) > new Date()) {
          setImpersonationData(data);
        } else {
          // Clear expired data
          localStorage.removeItem('impersonation_data');
        }
      } catch (e) {
        localStorage.removeItem('impersonation_data');
      }
    }
  }, []);

  const handleEndImpersonation = async () => {
    if (!impersonationData?.sessionToken) return;

    try {
      // Call end_impersonation RPC
      const { error } = await supabase.rpc('end_impersonation', {
        p_session_token: impersonationData.sessionToken
      });

      if (error) throw error;

      // Clear impersonation data
      localStorage.removeItem('impersonation_data');
      
      toast.success('Impersonation session ended');
      
      // Reload to restore admin session
      window.location.href = '/admin/users';
    } catch (err) {
      toast.error('Failed to end impersonation: ' + err.message);
    }
  };

  if (!impersonationData) return null;

  const timeRemaining = new Date(impersonationData.expiresAt) - new Date();
  const minutesRemaining = Math.floor(timeRemaining / 60000);

  return (
    <div className="bg-amber-400 text-amber-950 px-4 py-2 text-sm border-b border-amber-500">
      <div className="max-w-7xl mx-auto flex items-center justify-between">
        <div className="flex items-center gap-2">
          <EyeIcon className="h-5 w-5 flex-shrink-0" />
          <span className="font-semibold">
            Impersonating: {impersonationData.targetName || 'User'}
          </span>
          <span className="text-amber-900/80 hidden sm:inline">
            (Session expires in {minutesRemaining}m)
          </span>
        </div>
        <div className="flex items-center gap-3">
          <span className="text-xs bg-amber-600/20 px-2 py-0.5 rounded font-medium">
            View-only mode
          </span>
          <button
            onClick={handleEndImpersonation}
            className="bg-amber-800 hover:bg-amber-900 text-white px-3 py-1 rounded text-xs font-medium transition-colors focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-amber-600 focus-visible:ring-offset-2"
          >
            End Session
          </button>
        </div>
      </div>
    </div>
  );
};

export default Header;