import React, { useState, useEffect } from 'react';
import { Tab } from '@headlessui/react';
import { useAuth } from '../../contexts/AuthContext';
import { adminRpc, getAdminUsers, searchAdminUserByEmail } from '../../api/admin';
import { getMfaAal } from '../../api/auth';
import toast from 'react-hot-toast';
import logger from '../../utils/logger';
import { toFriendlyToast } from '../../utils/errors';
import { changeUserRole } from '../../utils/changeUserRole';
import ContentApproval from './ContentApproval';
import CSVExport from './CSVExport';
import AdminUsersPage from './users/AdminUsersPage';
import { Link, useSearchParams } from 'react-router-dom';
import { getEffectiveRole } from '../../utils/roleRouting';
import {
  Cog6ToothIcon,
  ShieldCheckIcon,
  UsersIcon,
  DocumentCheckIcon,
  ClipboardDocumentListIcon,
  WrenchScrewdriverIcon,
  ChatBubbleLeftRightIcon,
  CircleStackIcon,
  NewspaperIcon,
  EnvelopeIcon,
  ArrowDownTrayIcon,
  CubeIcon,
} from '@heroicons/react/24/outline';
import AdminNewsPage from '../../pages/AdminNewsPage';
import PermissionGate from '../PermissionGate';
import SecurityCheck from './SecurityCheck';
import MobileTabSheet from '../common/MobileTabSheet';
import HealthDashboard from './HealthDashboard';
import AppSettings from './AppSettings';
import SuperAdminPanel from './SuperAdminPanel';
import TenantPackageSettings from './TenantPackageSettings';
import { ROLE_LABELS } from '../../utils/roleLabels';
import useDataActionGuard from '../../hooks/useDataActionGuard';

// Reports component that includes CSV Export functionality, Metrics Export, and Feedback Report
const Reports = () => {
  const { isSuperAdmin: checkIsSuperAdmin } = useAuth();
  const { canExport, blockReason } = useDataActionGuard();
  const isSuperAdmin = checkIsSuperAdmin();
  const [exporting, setExporting] = useState(false);
  const [exportError, setExportError] = useState(null);

  const handleExportMetrics = async () => {
    try {
      setExporting(true);
      setExportError(null);
      const data = await adminRpc('export_admin_metrics', { p_format: 'json' });
      const blob = new Blob([JSON.stringify(data, null, 2)], { type: 'application/json' });
      const url = URL.createObjectURL(blob);
      const a = document.createElement('a');
      a.href = url;
      a.download = `forgecircle-metrics-${new Date().toISOString().slice(0, 10)}.json`;
      a.click();
      URL.revokeObjectURL(url);
      toast.success('Metrics exported successfully');
    } catch (err) {
      const errorMsg = err.message || 'Unknown error';
      setExportError(errorMsg);
      toast.error(`Export failed: ${errorMsg}`);
    } finally {
      setExporting(false);
    }
  };

  return (
    <div className="p-4">
      <h2 className="text-lg font-semibold mb-4">Reports & Data Management</h2>

      {isSuperAdmin && (
        <div className="mb-6 bg-[var(--fc-surface)] shadow rounded-lg p-4 border border-[var(--fc-border-soft)]">
          <h3 className="text-md font-medium mb-4 flex items-center text-[var(--fc-primary-text)]">
            <ChatBubbleLeftRightIcon className="h-5 w-5 mr-2" />
            User Feedback Reports
          </h3>
          <p className="mb-4 text-sm text-[var(--fc-text-body)]">
            View and manage feedback submitted by users across the platform. Monitor issues, feature requests, and improvement suggestions.
          </p>
          <Link
            to="/admin/feedback"
            className="inline-flex items-center px-4 py-2 border border-transparent text-sm font-medium rounded-md shadow-sm text-[var(--fc-text-on-primary)] bg-[var(--fc-primary)] hover:bg-[var(--fc-primary-hover)] focus:outline-none focus:ring-2 focus:ring-offset-2 focus:ring-[var(--fc-primary)]"
          >
            View Feedback Reports
          </Link>
        </div>
      )}

      <div className="mb-6 bg-[var(--fc-surface)] shadow rounded-lg p-4 border border-[var(--fc-border-soft)]">
        <h3 className="text-md font-medium mb-4 flex items-center text-[var(--fc-primary-text)]">
          <ArrowDownTrayIcon className="h-5 w-5 mr-2" />
          Export Admin Metrics
        </h3>
        <p className="mb-4 text-sm text-[var(--fc-text-body)]">
          Download a JSON snapshot of current platform metrics for offline analysis or support tickets.
        </p>
        {exportError && (
          <div className="mb-4 p-3 bg-red-50 border border-red-200 rounded-md">
            <p className="text-sm text-red-700">{exportError}</p>
          </div>
        )}
        <button
          onClick={canExport ? handleExportMetrics : undefined}
          disabled={exporting || !canExport}
          title={!canExport ? blockReason : ''}
          className="inline-flex items-center px-4 py-2 border border-transparent text-sm font-medium rounded-md shadow-sm text-[var(--fc-text-on-primary)] bg-[var(--fc-primary)] hover:bg-[var(--fc-primary-hover)] focus:outline-none focus:ring-2 focus:ring-offset-2 focus:ring-[var(--fc-primary)] disabled:opacity-50 disabled:cursor-not-allowed"
        >
          {exporting ? 'Exporting…' : 'Export Metrics'}
        </button>
      </div>

      <div className="mb-6 bg-[var(--fc-surface)] shadow rounded-lg p-4 border border-[var(--fc-border-soft)]">
        <h3 className="text-md font-medium mb-4 flex items-center text-[var(--fc-primary-text)]">
          <CircleStackIcon className="h-5 w-5 mr-2" />
          Data Validation Tools
        </h3>
        <p className="mb-4 text-sm text-[var(--fc-text-body)]">
          Run data validation checks to identify integrity issues, duplicates, and inconsistencies across the platform.
        </p>
        <Link
          to="/admin/data-tools"
          className="inline-flex items-center px-4 py-2 border border-transparent text-sm font-medium rounded-md shadow-sm text-[var(--fc-text-on-primary)] bg-[var(--fc-primary)] hover:bg-[var(--fc-primary-hover)] focus:outline-none focus:ring-2 focus:ring-offset-2 focus:ring-[var(--fc-primary)]"
        >
          Open Data Tools
        </Link>
      </div>

      <div className="bg-[var(--fc-surface)] shadow rounded-lg p-4 border border-[var(--fc-border-soft)]">
        <h3 className="text-md font-medium mb-4 flex items-center text-[var(--fc-success-text)]">
          <ClipboardDocumentListIcon className="h-5 w-5 mr-2" />
          CSV Import/Export
        </h3>
        <CSVExport />
      </div>
    </div>
  );
}

// System Administration component focused on institute owner (tenant-level) management.
// NOTE: This manages the institute_owner TENANT role, NOT the platform_owner PLATFORM role.
// Platform-level super admin changes go through SuperAdminPanel.js with two-person approval.
// P0-2 fix: Corrected labels from "Super Admin" to "Institute Owner" and added MFA check.
const SystemAdministration = () => {
  const { user } = useAuth();
  const [loading, setLoading] = useState(false);
  const [adminUsers, setAdminUsers] = useState([]);
  const [targetEmail, setTargetEmail] = useState('');
  const [showConfirmation, setShowConfirmation] = useState(false);
  const [selectedUserForRoleChange, setSelectedUserForRoleChange] = useState(null);
  const [mfaVerified, setMfaVerified] = useState(false);

  // P0-2 fix: Require MFA (AAL2) for institute_owner role changes
  // P2 fix: Added mounted flag to prevent state update on unmounted component
  React.useEffect(() => {
    let mounted = true;
    const checkMfa = async () => {
      try {
        const data = await getMfaAal();
        if (mounted && data?.currentLevel === 'aal2') {
          setMfaVerified(true);
        }
      } catch (mfaErr) {
        logger.error('MFA check failed — defaulting to not verified:', mfaErr);
      }
    };
    checkMfa();
    return () => { mounted = false; };
  }, []);

  // Fetch admin users when component mounts
  React.useEffect(() => {
    fetchAdminUsers();
  }, []);

  const fetchAdminUsers = async () => {
    setLoading(true);
    try {
      const data = await getAdminUsers();
      setAdminUsers(data || []);
    } catch (err) {
      logger.error('Error fetching admin users:', err);
      toFriendlyToast(toast, err, 'Could not load admin users. Please try again.');
    } finally {
      setLoading(false);
    }
  };

  const handleInstituteOwnerAssignment = async (userIdToUpdate, makeOwner) => {
    // P0-2 fix: Require MFA (AAL2) for role changes
    if (!mfaVerified) {
      toast.error('Two-factor authentication (AAL2) is required to change Institute Owner roles. Please enable MFA in your account settings.');
      return;
    }
    setLoading(true);
    try {
      const target =
        adminUsers.find((u) => u.id === userIdToUpdate) || selectedUserForRoleChange;

      const oldRole = target?.role || 'admin';
      const newRole = makeOwner ? 'institute_owner' : 'admin';

      const { success } = await changeUserRole({
        userId: userIdToUpdate,
        currentUserId: user?.id,
        oldRole,
        newRole,
      });

      if (!success) {
        return;
      }

      await fetchAdminUsers(); // Refresh the list
    } catch (err) {
      logger.error('Error updating user role:', err);
      toFriendlyToast(toast, err, 'Failed to update role. Please try again.');
    } finally {
      setShowConfirmation(false);
      setSelectedUserForRoleChange(null);
      setLoading(false);
    }
  };

  const handleEmailSearch = async () => {
    if (!targetEmail.trim()) {
      toast.error('Please enter a valid email address');
      return;
    }

    setLoading(true);
    try {
      const data = await searchAdminUserByEmail(targetEmail);

      if (!data) {
        toast.error('No user found with that email');
        return;
      }

      setSelectedUserForRoleChange(data);
      setShowConfirmation(true);
    } catch (err) {
      logger.error('Error searching for user:', err);
      toast.error('Failed to find user with that email');
    } finally {
      setLoading(false);
    }
  };

  return (
    <div className="p-6 max-w-4xl mx-auto">
      <div className="mb-6">
        <HealthDashboard />
      </div>
      <div className="bg-[var(--fc-surface)] rounded-xl shadow-md p-6 mb-6">
        <div className="flex items-center mb-4">
          <ShieldCheckIcon className="h-6 w-6 text-[var(--fc-primary-text)] mr-2" />
          <h2 className="text-xl font-semibold text-[var(--fc-text-body)]">System Administration</h2>
        </div>
        <p className="text-[var(--fc-text-body)] mb-6">Manage institute owners and critical tenant settings.</p>

        <div className="mb-8">
          <h3 className="text-lg font-medium text-[var(--fc-text-body)] mb-4">Assign Institute Owner Role</h3>
          <div className="flex gap-2 mb-4">
            <input
              type="email"
              placeholder="Enter user's email to find"
              value={targetEmail}
              onChange={(e) => setTargetEmail(e.target.value)}
              className="flex-1 rounded border border-[var(--fc-border-strong)] p-2"
            />
            <button
              onClick={handleEmailSearch}
              disabled={loading}
              className="bg-[var(--fc-primary)] text-[var(--fc-text-on-primary)] rounded px-4 py-2 hover:bg-[var(--fc-primary-hover)] transition"
            >
              {loading ? 'Searching...' : 'Find User & Assign'}
            </button>
          </div>
        </div>

        {showConfirmation && selectedUserForRoleChange && (
          <div className="bg-[var(--fc-accent-soft)] border border-[var(--fc-border)] rounded-lg p-4 mb-6">
            <h4 className="font-medium text-[var(--fc-accent-text)] mb-2">Confirm Role Change</h4>
            <p className="text-[var(--fc-accent-text)] mb-3">
              Are you sure you want to make <span className="font-semibold">{selectedUserForRoleChange.email}</span> an Institute Owner?
            </p>
            {!mfaVerified && (
              <p className="text-[var(--fc-error-text)] text-sm mb-3">
                Two-factor authentication (AAL2) is required. Please enable MFA in your account settings first.
              </p>
            )}
            <div className="flex gap-2">
              <button
                onClick={() => handleInstituteOwnerAssignment(selectedUserForRoleChange.id, true)}
                className="bg-[var(--fc-accent-text)] text-[var(--fc-text-on-primary)] rounded px-3 py-1 text-sm hover:bg-[var(--fc-accent-text)]"
                disabled={loading}
              >
                {loading ? 'Processing...' : 'Confirm'}
              </button>
              <button
                onClick={() => setShowConfirmation(false)}
                className="bg-[var(--fc-border-strong)] text-[var(--fc-text-body)] rounded px-3 py-1 text-sm hover:bg-[var(--fc-border-strong)]"
                disabled={loading}
              >
                Cancel
              </button>
            </div>
          </div>
        )}

        <div>
          <h3 className="text-lg font-medium text-[var(--fc-text-body)] mb-4">Current Admins & Institute Owners</h3>
          {loading && (
            <div className="space-y-3">
              {[1, 2, 3].map(i => (
                <div key={i} className="border-b border-[var(--fc-border-soft)] py-3 flex justify-between items-center animate-pulse">
                  <div className="flex-1">
                    <div className="h-4 bg-[var(--fc-border-soft)] rounded w-32 mb-2"></div>
                    <div className="h-3 bg-[var(--fc-border-soft)] rounded w-48"></div>
                  </div>
                  <div className="flex items-center gap-2">
                    <div className="h-6 bg-[var(--fc-border-soft)] rounded w-20"></div>
                    <div className="h-6 bg-[var(--fc-border-soft)] rounded w-24"></div>
                  </div>
                </div>
              ))}
            </div>
          )}
          {!loading && adminUsers.length === 0 && (
            <p className="text-[var(--fc-text-muted)]">No administrators found.</p>
          )}
          {!loading && adminUsers.map(admin => (
            <div key={admin.id} className="border-b border-[var(--fc-border-soft)] py-3 flex justify-between items-center">
              <div>
                <div className="font-medium">
                  {admin.first_name} {admin.last_name}
                </div>
                <div className="text-[var(--fc-text-muted)] text-sm">{admin.email}</div>
              </div>
              <div className="flex items-center">
                <span className="px-2 py-1 text-xs rounded mr-4 bg-[var(--fc-primary-soft)] text-[var(--fc-primary-text)]">
                  {ROLE_LABELS[admin.role] || 'Admin'}
                </span>
                {admin.role === 'institute_owner' ? (
                  <button
                    onClick={() => {
                      setSelectedUserForRoleChange(admin);
                      setShowConfirmation(true);
                    }}
                    className="text-[var(--fc-error)] hover:text-[var(--fc-error-text)] text-sm"
                    disabled={admin.id === user?.id}
                    title={admin.id === user?.id ? "You cannot revoke your own Institute Owner role" : ""}
                  >
                    {admin.id !== user?.id ? 'Revoke Institute Owner' : 'Current User'}
                  </button>
                ) : (
                  <button
                    onClick={() => {
                      setSelectedUserForRoleChange(admin);
                      setShowConfirmation(true);
                    }}
                    className="text-[var(--fc-primary)] hover:text-[var(--fc-primary-text)] text-sm"
                  >
                    Make Institute Owner
                  </button>
                )}
              </div>
            </div>
          ))}
        </div>
      </div>
    </div>
  );
};


const AdminSettings = () => {
  const { isSuperAdmin: checkIsSuperAdmin, getUserRole, hasPermission } = useAuth();
  const isSuperAdmin = checkIsSuperAdmin();
  const userRole = getUserRole();
  const [selectedIndex, setSelectedIndex] = useState(0);
  const [searchParams] = useSearchParams();

  // Define the consolidated tabs
  const tabs = [
    {
      name: 'Users',
      icon: UsersIcon,
      component: <AdminUsersPage />,
      permission: 'approve_users',
      superAdminOnly: false,
      allowedRoles: ['admin', 'institute_owner'],
    },
    {
      name: 'Content',
      icon: DocumentCheckIcon,
      component: <ContentApproval />,
      permission: 'approve_content',
      superAdminOnly: false,
    },
    {
      name: 'News',
      icon: NewspaperIcon,
      component: <AdminNewsPage />,
      permission: 'approve_content',
      superAdminOnly: false,
    },
    {
      name: 'Email',
      icon: EnvelopeIcon,
      component: (
        <div className="bg-[var(--fc-surface)] rounded-xl border border-[var(--fc-border)] p-8 text-center">
          <EnvelopeIcon className="w-10 h-10 text-ocean-500 mx-auto mb-3" />
          <h2 className="text-lg font-semibold text-[var(--fc-text-heading)] mb-1">Email Templates</h2>
          <p className="text-sm text-[var(--fc-text-muted)] mb-4">
            Manage transactional, marketing, notification, and system email templates.
          </p>
          <Link
            to="/admin/email-templates"
            className="inline-flex items-center gap-2 px-4 py-2 rounded-lg bg-ocean-600 text-[var(--fc-text-on-primary)] text-sm font-medium hover:bg-ocean-700 transition-colors"
          >
            Open Email Templates
          </Link>
        </div>
      ),
      permission: 'admin.console.manage_settings',
      superAdminOnly: false,
    },
    {
      name: 'Mentors',
      icon: ShieldCheckIcon,
      component: (
        <div className="bg-[var(--fc-surface)] rounded-xl border border-[var(--fc-border)] p-8 text-center">
          <ShieldCheckIcon className="w-10 h-10 text-ocean-500 mx-auto mb-3" />
          <h2 className="text-lg font-semibold text-[var(--fc-text-heading)] mb-1">Mentorship Approvals</h2>
          <p className="text-sm text-[var(--fc-text-muted)] mb-4">
            Review and approve mentor and mentee applications from alumni, admin staff, and students.
          </p>
          <Link
            to="/admin/mentor-approvals"
            className="inline-flex items-center gap-2 px-4 py-2 rounded-lg bg-ocean-600 text-[var(--fc-text-on-primary)] text-sm font-medium hover:bg-ocean-700 transition-colors"
          >
            Open Mentorship Approvals
          </Link>
        </div>
      ),
      permission: 'tenant.content.moderate',
      superAdminOnly: false,
    },
    {
      name: 'System',
      icon: WrenchScrewdriverIcon,
      component: <SystemAdministration />,
      permission: 'manage_settings',
      superAdminOnly: false,
    },
    {
      name: 'Security',
      icon: ShieldCheckIcon,
      component: <SecurityCheck />,
      permission: 'manage_settings',
      superAdminOnly: false,
    },
    {
      name: 'App Settings',
      icon: Cog6ToothIcon,
      component: <AppSettings />,
      permission: 'manage_settings',
      allowedRoles: ['institute_owner'],
      superAdminOnly: false,
    },
    {
      name: 'Package & Billing',
      icon: CubeIcon,
      component: <TenantPackageSettings />,
      permission: 'tenant.settings.manage',
      superAdminOnly: false,
    },
    {
      name: 'Platform Owner',
      icon: ShieldCheckIcon,
      component: <SuperAdminPanel />,
      permission: 'platform.tenants.manage',
      superAdminOnly: true,
    },
  ];

  // Only include Reports tab if user has admin.console.access (admin and platform_owner)
  if (hasPermission('admin.console.access')) {
    tabs.push({
      name: 'Reports',
      icon: ClipboardDocumentListIcon,
      component: <Reports />,
      permission: 'admin.console.access',
      superAdminOnly: false,
    });
  }

  const availableTabs = tabs; // All tabs visible except Reports gated above

  // Deep-link support: read ?tab= from URL and set initial selected index
  useEffect(() => {
    const tabParam = searchParams.get('tab');
    if (tabParam) {
      const idx = availableTabs.findIndex(t => t.name.toLowerCase() === tabParam.toLowerCase());
      if (idx >= 0) {
        setSelectedIndex(idx);
      }
    }
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, []); // run once on mount only — intentionally omitting availableTabs and searchParams

  return (
    <div className="space-y-6">
      <Tab.Group selectedIndex={selectedIndex} onChange={setSelectedIndex}>
        {/* Header card: title, subtitle, and tab bar */}
        <div className="rounded-xl border border-[var(--fc-border-soft)] bg-[var(--fc-surface)] shadow-sm p-4 sm:p-5">
          <div>
            <h1 className="flex items-center text-base sm:text-lg font-semibold text-[var(--fc-text-heading)]">
              <Cog6ToothIcon className="w-5 h-5 sm:w-6 sm:h-6 mr-2 text-ocean-600" />
              <span>Admin Settings</span>
            </h1>
            <p className="mt-1 text-xs sm:text-sm text-[var(--fc-text-muted)]">
              Manage users, content, security and system configuration.
            </p>
          </div>

          <div className="mt-3 sm:mt-4 relative">
            {/* Mobile: bottom-sheet tab switcher */}
            <div className="md:hidden">
              <MobileTabSheet
                title="Admin Menu"
                activeKey={String(selectedIndex)}
                onChange={(key) => setSelectedIndex(Number(key))}
                tabs={availableTabs.map((tab, idx) => {
                  const Icon = tab.icon;
                  return {
                    key: String(idx),
                    label: tab.name,
                    icon: <Icon className="w-5 h-5" />,
                  };
                })}
              />
            </div>
            {/* Desktop: scrollable pill tab bar */}
            <div className="hidden md:block">
              <Tab.List
                className="flex items-center gap-1 overflow-x-auto rounded-lg bg-ocean-50/60 p-1"
                role="tablist"
              >
                {availableTabs.map((tab, tabIdx) => {
                  const Icon = tab.icon;
                  return (
                    <Tab
                      key={tab.name}
                      id={`tab-${tabIdx}`}
                      className={({ selected }) =>
                        `flex-shrink-0 inline-flex items-center gap-2 rounded-lg px-3 sm:px-4 py-2 sm:py-2.5 text-xs sm:text-sm font-medium focus:outline-none focus-visible:ring-2 focus-visible:ring-ocean-500 focus-visible:ring-offset-2 focus-visible:ring-offset-white ${
                          selected
                            ? 'bg-[var(--fc-surface)] text-ocean-700 shadow-sm border border-ocean-100'
                            : 'bg-transparent text-[var(--fc-text-body)] hover:bg-[var(--fc-surface-soft)] hover:text-ocean-800'
                        }`
                      }
                    >
                      {({ selected }) => (
                        <>
                          <Icon
                            className={`h-4 w-4 sm:h-5 sm:w-5 ${
                              selected ? 'text-ocean-600' : 'text-[var(--fc-text-muted)]'
                            }`}
                          />
                          <span className="whitespace-nowrap">{tab.name}</span>
                        </>
                      )}
                    </Tab>
                  );
                })}
              </Tab.List>
            </div>
          </div>
        </div>

        {/* Main Content with Tab Panels */}
        <div className="glass-card rounded-lg p-2 sm:p-6">
          {/* Context breadcrumb — disambiguates Settings > X from standalone routes */}
          <div className="flex items-center gap-1.5 px-2 pt-1 pb-2 text-xs text-[var(--fc-text-muted)]">
            <Link to="/admin/settings" className="hover:text-ocean-600">Settings</Link>
            <span>/</span>
            <span className="font-medium text-[var(--fc-text-body)]">
              {availableTabs[selectedIndex]?.name || ''}
            </span>
          </div>
          <Tab.Panels className="mt-4">
            {availableTabs.map((tab, idx) => {
              const effectiveUserRole = getEffectiveRole(userRole) || userRole || '';
              const isRoleAllowed =
                !tab.allowedRoles || tab.allowedRoles.map((r) => getEffectiveRole(r) || r).includes(effectiveUserRole);
              const shouldUsePermissionGate =
                !isSuperAdmin &&
                !isRoleAllowed;

              const fallbackCard = (
                <div className="bg-[var(--fc-accent-soft)] p-8 rounded-lg text-center">
                  <ShieldCheckIcon className="w-12 h-12 text-[var(--fc-accent-text)] mx-auto mb-4" />
                  <h3 className="text-lg font-bold text-[var(--fc-accent-text)]">Permission Required</h3>
                  <p className="text-[var(--fc-accent-text)]">
                    You need additional permissions to access this section.
                  </p>
                </div>
              );

              let panelContent = null;
              if (!isRoleAllowed) {
                panelContent = fallbackCard;
              } else if (shouldUsePermissionGate) {
                panelContent = (
                  <PermissionGate permissions={tab.permission} fallback={fallbackCard}>
                    {tab.component}
                  </PermissionGate>
                );
              } else {
                panelContent = tab.component;
              }

              return (
                <Tab.Panel
                  key={idx}
                  className="rounded-lg bg-[var(--fc-surface)] p-1 focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-ocean-500"
                  role="tabpanel"
                  aria-labelledby={`tab-${idx}`}
                >
                  {panelContent}
                </Tab.Panel>
              );
            })}
          </Tab.Panels>
        </div>
      </Tab.Group>
    </div>
  )
}

export default AdminSettings;

