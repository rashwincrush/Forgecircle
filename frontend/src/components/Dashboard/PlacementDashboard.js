import React, { useState, useEffect } from 'react';
import { useNavigate } from 'react-router-dom';
import { useAuth } from '../../contexts/AuthContext';
import {
  BuildingOffice2Icon,
  RocketLaunchIcon,
  ClipboardDocumentListIcon,
  ChartBarIcon,
  BriefcaseIcon,
  CheckCircleIcon,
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
  const [stats, setStats] = useState({ companies: 0, drives: 0, openDrives: 0, partners: 0 });
  const [loading, setLoading] = useState(true);

  useEffect(() => {
    const loadStats = async () => {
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
        });
      } catch {
        // Stats are non-critical; silently fail
      } finally {
        setLoading(false);
      }
    };
    loadStats();
  }, []);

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
      path: '/admin/placement/reports',
      icon: ChartBarIcon,
      'data-testid': 'po-card-reports',
    },
  ];

  const statCards = [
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
      color: 'bg-green-100 text-green-600',
    },
    {
      label: 'Total Drives',
      value: stats.drives,
      icon: RocketLaunchIcon,
      color: 'bg-purple-100 text-purple-600',
    },
    {
      label: 'Open Drives',
      value: stats.openDrives,
      icon: BriefcaseIcon,
      color: 'bg-amber-100 text-amber-600',
    },
  ];

  return (
    <div className="min-h-screen bg-gradient-to-br from-ocean-50 to-ocean-100 p-6">
      <div className="max-w-5xl mx-auto">
        <div className="mb-8">
          <h1 className="text-3xl font-bold text-gray-900">Placement Officer Dashboard</h1>
          <p className="mt-2 text-gray-600">Welcome, {displayName}. Manage placement operations below.</p>
        </div>

        {/* Stats */}
        <div className="grid grid-cols-2 lg:grid-cols-4 gap-4 mb-8" role="region" aria-label="Placement statistics">
          {statCards.map((stat) => (
            <div
              key={stat.label}
              className="bg-white rounded-lg shadow-sm p-4"
              aria-label={`${stat.label}: ${loading ? 'loading' : stat.value}`}
            >
              <div className="flex items-center gap-3">
                <div className={`flex-shrink-0 w-10 h-10 rounded-full ${stat.color} flex items-center justify-center`}>
                  <stat.icon className="h-5 w-5" aria-hidden="true" />
                </div>
                <div>
                  <p className="text-2xl font-bold text-gray-900">
                    {loading ? '…' : stat.value}
                  </p>
                  <p className="text-xs text-gray-500">{stat.label}</p>
                </div>
              </div>
            </div>
          ))}
        </div>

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
