/**
 * AdminReferralImpactPage -- Admin view of alumni referral funnel
 * Reuses alumni_referrals + jobs tables (Phase 3B)
 * FADOS V4
 */

import React, { useEffect, useState } from 'react';
import { fetchAdminReferralImpact } from '../../../api/placementApi';
import { useNotification } from '../../../hooks/useNotification';
import PlacementFeatureGate from '../../Placement/PlacementFeatureGate';

export default function AdminReferralImpactPage() {
  const { showError } = useNotification();
  const [referrals, setReferrals] = useState([]);
  const [loading, setLoading] = useState(true);
  const [filters, setFilters] = useState({
    alumniName: '',
    jobTitle: '',
    outcome: 'all',
  });

  useEffect(() => {
    const load = async () => {
      setLoading(true);
      const { data, error } = await fetchAdminReferralImpact();
      if (error) {
        showError(`Failed to load referrals: ${error.message}`);
      } else {
        setReferrals(data || []);
      }
      setLoading(false);
    };
    load();
  }, [showError]);

  const filtered = referrals.filter((r) => {
    const matchAlumni = !filters.alumniName ||
      (r.sharer?.full_name || '').toLowerCase().includes(filters.alumniName.toLowerCase());
    const matchJob = !filters.jobTitle ||
      (r.jobs?.title || '').toLowerCase().includes(filters.jobTitle.toLowerCase());
    const matchOutcome = filters.outcome === 'all' || r.outcome_status === filters.outcome;
    return matchAlumni && matchJob && matchOutcome;
  });

  // Aggregate stats
  const stats = {
    total: referrals.length,
    applied: referrals.filter((r) => r.converted_to_application_at).length,
    offered: referrals.filter((r) => r.converted_to_offer_at).length,
    hired: referrals.filter((r) => r.outcome_status === 'hired').length,
  };

  if (loading) {
    return (
      <PlacementFeatureGate>
        <div className="flex justify-center py-12">
          <div className="animate-spin rounded-full h-8 w-8 border-b-2 border-ocean-500"></div>
        </div>
      </PlacementFeatureGate>
    );
  }

  return (
    <PlacementFeatureGate>
      <div className="container mx-auto p-4 space-y-6">
        <div className="flex justify-between items-center mb-6">
          <div>
            <h1 className="text-2xl font-bold">Referral Impact</h1>
            <p className="text-sm text-gray-600">Alumni referral funnel across all drives</p>
          </div>
        </div>

        {/* Stats Cards */}
        <div className="grid grid-cols-2 md:grid-cols-4 gap-4">
          {[
            { label: 'Total Referrals', value: stats.total },
            { label: 'Applied', value: stats.applied },
            { label: 'Offered', value: stats.offered },
            { label: 'Hired', value: stats.hired },
          ].map((s) => (
            <div key={s.label} className="bg-white rounded-lg shadow p-4 text-center">
              <div className="text-2xl font-bold text-ocean-600">{s.value}</div>
              <div className="text-sm text-gray-500">{s.label}</div>
            </div>
          ))}
        </div>

        {/* Filters */}
        <div className="bg-white rounded-lg shadow p-4 flex flex-col md:flex-row gap-3">
          <input
            type="text"
            placeholder="Filter by alumni name..."
            value={filters.alumniName}
            onChange={(e) => setFilters((p) => ({ ...p, alumniName: e.target.value }))}
            className="min-h-[44px] rounded-md border-gray-300 shadow-sm focus:border-ocean-500 focus:ring-ocean-500 sm:text-sm"
          />
          <input
            type="text"
            placeholder="Filter by job title..."
            value={filters.jobTitle}
            onChange={(e) => setFilters((p) => ({ ...p, jobTitle: e.target.value }))}
            className="min-h-[44px] rounded-md border-gray-300 shadow-sm focus:border-ocean-500 focus:ring-ocean-500 sm:text-sm"
          />
          <select
            value={filters.outcome}
            onChange={(e) => setFilters((p) => ({ ...p, outcome: e.target.value }))}
            className="min-h-[44px] rounded-md border-gray-300 shadow-sm focus:border-ocean-500 focus:ring-ocean-500 sm:text-sm"
          >
            <option value="all">All Outcomes</option>
            <option value="pending">Pending</option>
            <option value="applied">Applied</option>
            <option value="shortlisted">Shortlisted</option>
            <option value="offered">Offered</option>
            <option value="hired">Hired</option>
            <option value="rejected">Rejected</option>
            <option value="withdrawn">Withdrawn</option>
          </select>
        </div>

        {/* Table */}
        <div className="bg-white rounded-lg shadow overflow-hidden">
          <div className="overflow-x-auto">
            <table className="min-w-full divide-y divide-gray-200">
              <thead className="bg-gray-50">
                <tr>
                  <th scope="col" className="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase">Alumni</th>
                  <th scope="col" className="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase">Job</th>
                  <th scope="col" className="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase">Company</th>
                  <th scope="col" className="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase">Outcome</th>
                  <th scope="col" className="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase">Applied At</th>
                </tr>
              </thead>
              <tbody className="bg-white divide-y divide-gray-200">
                {filtered.length === 0 && (
                  <tr>
                    <td colSpan={5} className="px-6 py-8 text-center text-gray-500">No referrals found.</td>
                  </tr>
                )}
                {filtered.map((r) => (
                  <tr key={r.id}>
                    <td className="px-6 py-4 whitespace-nowrap text-sm text-gray-900">
                      {r.sharer?.full_name || '—'}
                      <div className="text-xs text-gray-500">{r.sharer?.email}</div>
                    </td>
                    <td className="px-6 py-4 whitespace-nowrap text-sm text-gray-500">{r.jobs?.title || '—'}</td>
                    <td className="px-6 py-4 whitespace-nowrap text-sm text-gray-500">{r.jobs?.company_name || '—'}</td>
                    <td className="px-6 py-4 whitespace-nowrap">
                      <span className={`px-2 py-1 rounded-full text-xs font-medium capitalize ${
                        r.outcome_status === 'hired' ? 'bg-green-100 text-green-800' :
                        r.outcome_status === 'offered' ? 'bg-purple-100 text-purple-800' :
                        r.outcome_status === 'applied' ? 'bg-blue-100 text-blue-800' :
                        r.outcome_status === 'rejected' ? 'bg-red-100 text-red-800' :
                        'bg-gray-100 text-gray-800'
                      }`}>
                        {r.outcome_status}
                      </span>
                    </td>
                    <td className="px-6 py-4 whitespace-nowrap text-sm text-gray-500">
                      {r.converted_to_application_at ? new Date(r.converted_to_application_at).toLocaleDateString() : '—'}
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        </div>
      </div>
    </PlacementFeatureGate>
  );
}
