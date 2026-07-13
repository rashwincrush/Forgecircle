import React, { useState, useEffect, useMemo, useCallback } from 'react';
import { useNavigate, Link } from 'react-router-dom';
import { useAuth } from '../../contexts/AuthContext';
import DashboardShell from './DashboardShell';
import {
  BuildingOffice2Icon,
  RocketLaunchIcon,
  ClipboardDocumentListIcon,
  ChartBarIcon,
  BriefcaseIcon,
  CheckCircleIcon,
  ExclamationTriangleIcon,
  ArrowRightIcon,
  PlusIcon,
} from '@heroicons/react/24/outline';
import { fetchCompaniesForCrm, fetchPlacementDrives } from '../../api/placementApi';

/**
 * PlacementDashboard — landing page for the invite-only placement_officer role.
 * FC-UI-07: Refactored to use DashboardShell, deep-link to drive workspace,
 * and remove min-h-screen layout that broke the shared app shell.
 *
 * Structure:
 * - Header with welcome + date
 * - Primary actions: Create Drive, Manage Companies, View Reports
 * - Today's Actions: contextual queue based on open/draft drives
 * - Active Drives: deep-link to specific drive workspace
 * - Stat summary: open drives, companies, partners, drafts
 */
const PlacementDashboard = ({ user }) => {
  const navigate = useNavigate();
  const { profile, isBlocked } = useAuth();
  const displayName = profile?.full_name || user?.email || 'Placement Officer';
  const [stats, setStats] = useState({ companies: 0, drives: 0, openDrives: 0, partners: 0, draftDrives: 0 });
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState(null);
  const [openDrivesList, setOpenDrivesList] = useState([]);

  const loadStats = useCallback(async () => {
    setLoading(true);
    setError(null);
    try {
      const [companiesRes, drivesRes] = await Promise.all([
        fetchCompaniesForCrm(),
        fetchPlacementDrives(),
      ]);
      const companies = companiesRes.data || [];
      const drives = drivesRes.data || [];
      setStats({
        companies: companies.length,
        partners: companies.filter(c => c.relationship_status === 'partner').length,
        drives: drives.length,
        openDrives: drives.filter(d => d.status === 'open').length,
        draftDrives: drives.filter(d => d.status === 'draft').length,
      });
      setOpenDrivesList(drives.filter(d => d.status === 'open').slice(0, 5));
    } catch {
      setError('Failed to load dashboard data');
    } finally {
      setLoading(false);
    }
  }, []);

  useEffect(() => {
    loadStats();
  }, [loadStats]);

  const cards = [
    {
      label: 'Companies',
      description: 'Manage company relationships and CRM data.',
      path: '/admin/companies',
      icon: BuildingOffice2Icon,
      'data-testid': 'po-card-companies',
    },
    {
      label: 'Placement Drives',
      description: 'Create and manage placement drives, jobs, eligibility, applicants.',
      path: '/admin/placement-drives',
      icon: RocketLaunchIcon,
      'data-testid': 'po-card-drives',
    },
    {
      label: 'Reports',
      description: 'View department, batch, and company hiring reports.',
      path: '/admin/outcomes',
      icon: ChartBarIcon,
      'data-testid': 'po-card-reports',
    },
  ];

  const statCards = [
    {
      label: 'Open Drives',
      value: stats.openDrives,
      icon: RocketLaunchIcon,
      color: 'bg-green-100 text-green-600',
    },
    {
      label: 'Total Companies',
      value: stats.companies,
      icon: BuildingOffice2Icon,
      color: 'bg-blue-100 text-blue-600',
    },
    {
      label: 'Partner Companies',
      value: stats.partners,
      icon: CheckCircleIcon,
      color: 'bg-purple-100 text-purple-600',
    },
    {
      label: 'Draft Drives',
      value: stats.draftDrives,
      icon: BriefcaseIcon,
      color: 'bg-amber-100 text-amber-600',
    },
  ];

  const todaysActions = useMemo(() => {
    const actions = [];
    if (stats.openDrives > 0) {
      actions.push({
        label: `Review applicants for ${stats.openDrives} open drive${stats.openDrives !== 1 ? 's' : ''}`,
        path: '/admin/placement-drives',
        icon: ClipboardDocumentListIcon,
        priority: 'high',
      });
    }
    if (stats.draftDrives > 0) {
      actions.push({
        label: `Finalize ${stats.draftDrives} draft drive${stats.draftDrives !== 1 ? 's' : ''} pending publication`,
        path: '/admin/placement-drives',
        icon: ExclamationTriangleIcon,
        priority: 'medium',
      });
    }
    actions.push({
      label: 'View placement outcome reports',
      path: '/admin/outcomes',
      icon: ChartBarIcon,
      priority: 'low',
    });
    return actions;
  }, [stats]);

  const primaryActions = [
    { label: 'Create Drive', to: '/admin/placement-drives/new', icon: PlusIcon },
    { label: 'Manage Companies', to: '/admin/companies', icon: BuildingOffice2Icon, variant: 'outline' },
    { label: 'View Reports', to: '/admin/outcomes', icon: ChartBarIcon, variant: 'outline' },
  ];

  if (isBlocked) {
    return (
      <div className="flex items-center justify-center min-h-[50vh] px-4">
        <div className="text-center max-w-md">
          <h2 className="text-lg font-semibold text-[var(--fc-text-heading)] mb-2">Access restricted</h2>
          <p className="text-sm text-[var(--fc-text-muted)]">Your account is currently restricted. Please contact an administrator for assistance.</p>
        </div>
      </div>
    );
  }

  return (
    <DashboardShell
      breadcrumb="Placement Officer Dashboard"
      title={`Welcome, ${displayName.split(' ')[0]}`}
      subtitle={`Manage placement operations · ${new Date().toLocaleDateString('en-US', { month: 'long', day: 'numeric', year: 'numeric' })}`}
      primaryActions={primaryActions}
      loading={loading}
      error={error ? { message: error } : null}
      onRetry={loadStats}
    >
      {/* Today's Actions — contextual queue */}
      {todaysActions.length > 0 && (
        <div className="bg-[var(--fc-surface)] rounded-lg shadow-sm p-4 sm:p-6" role="region" aria-label="Today's actions">
          <h2 className="text-lg font-semibold text-[var(--fc-text-heading)] mb-4 flex items-center gap-2">
            <ClipboardDocumentListIcon className="h-5 w-5 text-ocean-600" aria-hidden="true" />
            Today's Actions
          </h2>
          <ul className="space-y-3">
            {todaysActions.map((action, idx) => (
              <li key={idx}>
                <button
                  onClick={() => navigate(action.path)}
                  className="w-full flex items-center justify-between text-left p-3 rounded-lg hover:bg-[var(--fc-surface-soft)] transition-colors focus:outline-none focus:ring-2 focus:ring-ocean-500"
                  aria-label={action.label}
                >
                  <div className="flex items-center gap-3">
                    <action.icon
                      className={`h-5 w-5 ${action.priority === 'high' ? 'text-red-500' : action.priority === 'medium' ? 'text-amber-500' : 'text-[var(--fc-text-muted)]'}`}
                      aria-hidden="true"
                    />
                    <span className="text-sm text-[var(--fc-text-body)]">{action.label}</span>
                  </div>
                  <ArrowRightIcon className="h-4 w-4 text-[var(--fc-text-muted)]" aria-hidden="true" />
                </button>
              </li>
            ))}
          </ul>
        </div>
      )}

      {/* Active Drives — deep-link to specific drive workspace */}
      {openDrivesList.length > 0 ? (
        <div className="bg-[var(--fc-surface)] rounded-lg shadow-sm p-4 sm:p-6" role="region" aria-label="Open drives quick access">
          <div className="flex flex-col sm:flex-row items-center justify-between mb-4">
            <h2 className="text-lg font-semibold text-[var(--fc-text-heading)]">Active Drives</h2>
            <Link
              to="/admin/placement-drives"
              className="text-sm font-semibold text-ocean-600 hover:text-ocean-700"
            >
              View all →
            </Link>
          </div>
          <ul className="divide-y divide-gray-100">
            {openDrivesList.map((drive) => (
              <li key={drive.id}>
                <button
                  onClick={() => navigate(`/admin/placement-drives/${drive.id}`)}
                  className="w-full flex items-center justify-between text-left py-3 hover:bg-[var(--fc-surface-soft)] transition-colors focus:outline-none focus:ring-2 focus:ring-ocean-500 rounded-lg px-3"
                  aria-label={`Open drive: ${drive.title}`}
                >
                  <div className="flex items-center gap-3">
                    <RocketLaunchIcon className="h-5 w-5 text-green-500" aria-hidden="true" />
                    <div>
                      <p className="text-sm font-medium text-[var(--fc-text-heading)]">{drive.title}</p>
                      <p className="text-xs text-[var(--fc-text-muted)]">{drive.companies?.name || '—'} · {drive.academic_year} · {drive.season}</p>
                    </div>
                  </div>
                  <ArrowRightIcon className="h-4 w-4 text-[var(--fc-text-muted)]" aria-hidden="true" />
                </button>
              </li>
            ))}
          </ul>
        </div>
      ) : (
        <div className="bg-[var(--fc-surface)] rounded-lg shadow-sm p-4 sm:p-6" role="region" aria-label="Active drives empty state">
          <h2 className="text-lg font-semibold text-[var(--fc-text-heading)] mb-2">Active Drives</h2>
          <p className="text-sm text-[var(--fc-text-muted)] mb-4">No active drives at the moment. Create a new drive to get started.</p>
          <Link to="/admin/placement-drives/new" className="inline-flex items-center text-sm font-medium text-ocean-600 hover:text-ocean-700">
            Create a new drive
            <ArrowRightIcon className="h-4 w-4 ml-1" aria-hidden="true" />
          </Link>
        </div>
      )}

      {/* Stat summary */}
      <div className="grid grid-cols-2 sm:grid-cols-2 md:grid-cols-3 lg:grid-cols-4 gap-4" role="region" aria-label="Placement statistics">
        {statCards.map((stat) => (
          <div
            key={stat.label}
            className="bg-[var(--fc-surface)] rounded-lg shadow-sm p-4"
            aria-label={`${stat.label}: ${stat.value}`}
          >
            <div className="flex items-center gap-3">
              <div className={`flex-shrink-0 w-10 h-10 rounded-full ${stat.color} flex items-center justify-center`}>
                <stat.icon className="h-5 w-5" aria-hidden="true" />
              </div>
              <div>
                <p className="text-xl sm:text-2xl font-bold text-[var(--fc-text-heading)]">{stat.value}</p>
                <p className="text-xs text-[var(--fc-text-muted)]">{stat.label}</p>
              </div>
            </div>
          </div>
        ))}
      </div>

      {/* Scoped access notice */}
      <div className="bg-[var(--fc-surface)] rounded-lg shadow-sm p-4 sm:p-6">
        <div className="flex items-start gap-3">
          <ClipboardDocumentListIcon className="h-5 w-5 text-ocean-600 mt-0.5" aria-hidden="true" />
          <div>
            <h3 className="text-sm font-semibold text-[var(--fc-text-heading)]">Scoped access only</h3>
            <p className="text-sm text-[var(--fc-text-muted)] mt-1">
              This account is limited to placement-related modules. It cannot access user management, payments, settings, exports, feature flags, or security pages.
            </p>
          </div>
        </div>
      </div>
    </DashboardShell>
  );
};

export default PlacementDashboard;
