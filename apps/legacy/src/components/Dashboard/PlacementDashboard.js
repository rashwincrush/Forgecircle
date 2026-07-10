import React, { useState, useEffect, useMemo, useCallback } from 'react';
import { useNavigate, Link } from 'react-router-dom';
import { useAuth } from '../../contexts/AuthContext';
import {
  BuildingOffice2Icon,
  RocketLaunchIcon,
  ClipboardDocumentListIcon,
  ChartBarIcon,
  BriefcaseIcon,
  CheckCircleIcon,
  ExclamationTriangleIcon,
  ArrowRightIcon,
} from '@heroicons/react/24/outline';
import { fetchCompaniesForCrm, fetchPlacementDrives } from '../../api/placementApi';

/**
 * PlacementDashboard — landing page for the invite-only placement_officer role.
 * Provides scoped quick-links to placement operations only. No access to
 * unrelated admin modules (users, payments, settings, exports, security, integrations).
 */
const PlacementDashboard = ({ user }) => {
  const navigate = useNavigate();
  const { profile } = useAuth();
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

  return (
    <div className="min-h-screen bg-gradient-to-br from-ocean-50 to-ocean-100 p-6">
      <div className="max-w-5xl mx-auto">
        <div className="mb-8">
          <h1 className="text-3xl font-bold text-gray-900">Placement Officer Dashboard</h1>
          <p className="mt-2 text-gray-600">Welcome, {displayName}. Manage placement operations below.</p>
        </div>

        {/* Error Banner */}
        {error && (
          <div className="mb-8 bg-red-50 border border-red-200 rounded-lg p-4" role="alert">
            <div className="flex items-start justify-between gap-4">
              <div className="flex items-start gap-3">
                <ExclamationTriangleIcon className="h-5 w-5 text-red-500 flex-shrink-0 mt-0.5" aria-hidden="true" />
                <div>
                  <p className="text-sm font-medium text-red-800">{error}</p>
                  <p className="text-xs text-red-600 mt-1">Please try again. If the problem persists, contact support.</p>
                </div>
              </div>
              <button
                onClick={loadStats}
                className="flex-shrink-0 px-3 py-1.5 text-sm font-medium text-red-700 bg-red-100 hover:bg-red-200 rounded-lg transition-colors focus:outline-none focus:ring-2 focus:ring-red-400"
              >
                Retry
              </button>
            </div>
          </div>
        )}

        {/* Today's Actions */}
        {!loading && todaysActions.length > 0 && (
          <div className="mb-8 bg-white rounded-lg shadow-sm p-6" role="region" aria-label="Today's actions">
            <h2 className="text-lg font-semibold text-gray-900 mb-4 flex items-center gap-2">
              <ClipboardDocumentListIcon className="h-5 w-5 text-ocean-600" aria-hidden="true" />
              Today's Actions
            </h2>
            <ul className="space-y-3">
              {todaysActions.map((action, idx) => (
                <li key={idx}>
                  <button
                    onClick={() => navigate(action.path)}
                    className="w-full flex items-center justify-between text-left p-3 rounded-lg hover:bg-gray-50 transition-colors focus:outline-none focus:ring-2 focus:ring-ocean-500"
                    aria-label={action.label}
                  >
                    <div className="flex items-center gap-3">
                      <action.icon
                        className={`h-5 w-5 ${action.priority === 'high' ? 'text-red-500' : action.priority === 'medium' ? 'text-amber-500' : 'text-gray-400'}`}
                        aria-hidden="true"
                      />
                      <span className="text-sm text-gray-700">{action.label}</span>
                    </div>
                    <ArrowRightIcon className="h-4 w-4 text-gray-400" aria-hidden="true" />
                  </button>
                </li>
              ))}
            </ul>
          </div>
        )}

        {/* Stats */}
        {loading ? (
          <div className="flex justify-center py-8">
            <div className="animate-spin rounded-full h-8 w-8 border-b-2 border-ocean-500"></div>
          </div>
        ) : (
          <div className="grid grid-cols-2 lg:grid-cols-4 gap-4 mb-8" role="region" aria-label="Placement statistics">
            {statCards.map((stat) => (
              <div
                key={stat.label}
                className="bg-white rounded-lg shadow-sm p-4"
                aria-label={`${stat.label}: ${stat.value}`}
              >
                <div className="flex items-center gap-3">
                  <div className={`flex-shrink-0 w-10 h-10 rounded-full ${stat.color} flex items-center justify-center`}>
                    <stat.icon className="h-5 w-5" aria-hidden="true" />
                  </div>
                  <div>
                    <p className="text-2xl font-bold text-gray-900">
                      {stat.value}
                    </p>
                    <p className="text-xs text-gray-500">{stat.label}</p>
                  </div>
                </div>
              </div>
            ))}
          </div>
        )}

        {/* Open Drives Quick Access */}
        {!loading && openDrivesList.length > 0 && (
          <div className="mb-8 bg-white rounded-lg shadow-sm p-6" role="region" aria-label="Open drives quick access">
            <h2 className="text-lg font-semibold text-gray-900 mb-4">Active Drives</h2>
            <ul className="divide-y divide-gray-100">
              {openDrivesList.map((drive) => (
                <li key={drive.id}>
                  <button
                    onClick={() => navigate(`/admin/placement-drives/${drive.id}`)}
                    className="w-full flex items-center justify-between text-left py-3 hover:bg-gray-50 transition-colors focus:outline-none focus:ring-2 focus:ring-ocean-500 rounded-lg px-3"
                    aria-label={`Open drive: ${drive.title}`}
                  >
                    <div className="flex items-center gap-3">
                      <RocketLaunchIcon className="h-5 w-5 text-green-500" aria-hidden="true" />
                      <div>
                        <p className="text-sm font-medium text-gray-900">{drive.title}</p>
                        <p className="text-xs text-gray-500">{drive.companies?.name || '—'} · {drive.academic_year} · {drive.season}</p>
                      </div>
                    </div>
                    <ArrowRightIcon className="h-4 w-4 text-gray-400" aria-hidden="true" />
                  </button>
                </li>
              ))}
            </ul>
          </div>
        )}

        {/* Active Drives Empty State */}
        {!loading && !error && openDrivesList.length === 0 && (
          <div className="mb-8 bg-white rounded-lg shadow-sm p-6" role="region" aria-label="Active drives empty state">
            <h2 className="text-lg font-semibold text-gray-900 mb-2">Active Drives</h2>
            <p className="text-sm text-gray-600 mb-4">No active drives at the moment. Create a new drive to get started.</p>
            <Link to="/admin/placement-drives/new" className="inline-flex items-center text-sm font-medium text-ocean-600 hover:text-ocean-700">
              Create a new drive
              <ArrowRightIcon className="h-4 w-4 ml-1" aria-hidden="true" />
            </Link>
          </div>
        )}

        {/* Navigation Cards */}
        <div className="grid grid-cols-1 md:grid-cols-3 gap-6">
          {cards.map((card) => (
            <button
              key={card.label}
              onClick={() => navigate(card.path)}
              data-testid={card['data-testid']}
              aria-label={`Go to ${card.label}`}
              className="text-left bg-white rounded-lg shadow-sm p-6 hover:shadow-md transition-shadow focus:outline-none focus:ring-2 focus:ring-ocean-500"
            >
              <div className="flex items-center gap-3 mb-3">
                <card.icon className="h-6 w-6 text-ocean-600" aria-hidden="true" />
                <h2 className="text-lg font-semibold text-gray-900">{card.label}</h2>
              </div>
              <p className="text-sm text-gray-600">{card.description}</p>
            </button>
          ))}
        </div>

        <div className="mt-8 bg-white rounded-lg shadow-sm p-6">
          <div className="flex items-start gap-3">
            <ClipboardDocumentListIcon className="h-5 w-5 text-ocean-600 mt-0.5" aria-hidden="true" />
            <div>
              <h3 className="text-sm font-semibold text-gray-900">Scoped access only</h3>
              <p className="text-sm text-gray-600 mt-1">
                This account is limited to placement-related modules. It cannot access user management, payments, settings, exports, feature flags, or security pages.
              </p>
            </div>
          </div>
        </div>
      </div>
    </div>
  );
};

export default PlacementDashboard;
