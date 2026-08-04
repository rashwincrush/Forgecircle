/**
 * AdminReferralImpactPage -- Admin view of alumni referral funnel
 * Reuses alumni_referrals + jobs tables (Phase 3B)
 * ForgeRouter V4
 */

import React, { useEffect, useMemo, useState } from 'react';
import { fetchAdminReferralImpact } from '../../../api/placementApi';
import { useNotification } from '../../../hooks/useNotification';
import { downloadCSV } from '../../../utils/csv';
import PlacementFeatureGate from '../../Placement/PlacementFeatureGate';
import useDataActionGuard from '../../../hooks/useDataActionGuard';
import { usePermissions } from '../../../hooks/usePermissions';

export default function AdminReferralImpactPage() {
  const { showError } = useNotification();
  const { canExport, blockReason } = useDataActionGuard();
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

  // Aggregation by alumni (top 10 by total referrals)
  const alumniAggregation = useMemo(() => {
    const map = {};
    referrals.forEach((r) => {
      const id = r.shared_by_profile_id;
      if (!map[id]) {
        map[id] = {
          id,
          name: r.sharer?.full_name || 'Unknown',
          email: r.sharer?.email || '',
          total: 0,
          applied: 0,
          offered: 0,
          hired: 0,
        };
      }
      map[id].total++;
      if (r.converted_to_application_at) map[id].applied++;
      if (r.converted_to_offer_at) map[id].offered++;
      if (r.outcome_status === 'hired') map[id].hired++;
    });
    return Object.values(map).sort((a, b) => b.total - a.total).slice(0, 10);
  }, [referrals]);

  // Aggregation by company (all companies, sorted by hired desc)
  const companyAggregation = useMemo(() => {
    const map = {};
    referrals.forEach((r) => {
      const name = r.jobs?.company_name || 'Unknown';
      if (!map[name]) {
        map[name] = {
          name,
          total: 0,
          applied: 0,
          offered: 0,
          hired: 0,
        };
      }
      map[name].total++;
      if (r.converted_to_application_at) map[name].applied++;
      if (r.converted_to_offer_at) map[name].offered++;
      if (r.outcome_status === 'hired') map[name].hired++;
    });
    return Object.values(map).sort((a, b) => b.hired - a.hired);
  }, [referrals]);

  const handleExportCSV = () => {
    const rows = filtered.map((r) => ({
      'Alumni Name': r.sharer?.full_name || '',
      'Alumni Email': r.sharer?.email || '',
      'Job Title': r.jobs?.title || '',
      'Company': r.jobs?.company_name || '',
      'Outcome': r.outcome_status || '',
      'Applied At': r.converted_to_application_at
        ? new Date(r.converted_to_application_at).toISOString()
        : '',
      'Offered At': r.converted_to_offer_at
        ? new Date(r.converted_to_offer_at).toISOString()
        : '',
    }));
    downloadCSV('referral-impact-export.csv', rows);
  };

  // Funnel bars
  const funnelStages = [
    { label: 'Total Referrals', value: stats.total, color: 'bg-blue-500' },
    { label: 'Applied', value: stats.applied, color: 'bg-indigo-500' },
    { label: 'Offered', value: stats.offered, color: 'bg-purple-500' },
    { label: 'Hired', value: stats.hired, color: 'bg-green-500' },
  ];

  // RCA-A3 fix: Defense-in-depth — verify placement staff role at component level.
  // Placement officers are NOT admins — check isPlacementStaff, not isAdminLike.
  const { isPlacementStaff } = usePermissions();
  if (!isPlacementStaff) {
    return <div className="p-6 text-center text-gray-500">You do not have permission to access this page.</div>;
  }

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
          <button
            type="button"
            data-testid="referral-export-csv"
            onClick={canExport ? handleExportCSV : undefined}
            disabled={!canExport}
            title={!canExport ? blockReason : ''}
            className="inline-flex items-center px-4 py-2 border border-transparent text-sm font-medium rounded-md text-white bg-ocean-600 hover:bg-ocean-700 focus:outline-none focus:ring-2 focus:ring-offset-2 focus:ring-ocean-500 disabled:opacity-50 disabled:cursor-not-allowed"
          >
            Export CSV
          </button>
        </div>

        {/* Funnel Visualization */}
        <div className="bg-white rounded-lg shadow p-6 space-y-4">
          <h2 className="text-lg font-semibold text-gray-800">Conversion Funnel</h2>
          {funnelStages.map((stage) => {
            const pct = stats.total > 0 ? Math.round((stage.value / stats.total) * 100) : 0;
            return (
              <div key={stage.label} data-testid={`funnel-stage-${stage.label.toLowerCase().replace(/\s+/g, '-')}`}>
                <div className="flex justify-between items-center mb-1">
                  <span className="text-sm font-medium text-gray-700">{stage.label}</span>
                  <span className="text-sm text-gray-500">
                    {stage.value} ({pct}%)
                  </span>
                </div>
                <div className="w-full bg-gray-100 rounded-full h-6 overflow-hidden">
                  <div
                    className={`${stage.color} h-6 rounded-full transition-all duration-300 flex items-center justify-end pr-2`}
                    style={{ width: `${pct}%` }}
                  >
                    {stage.value > 0 && (
                      <span className="text-xs font-semibold text-white">{stage.value}</span>
                    )}
                  </div>
                </div>
              </div>
            );
          })}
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

        {/* Top Referring Alumni */}
        <div className="bg-white rounded-lg shadow overflow-hidden">
          <div className="px-6 py-4 border-b border-gray-200">
            <h2 className="text-lg font-semibold text-gray-800">Top Referring Alumni</h2>
          </div>
          <div className="overflow-x-auto">
            <table className="min-w-full divide-y divide-gray-200" data-testid="alumni-aggregation-table">
              <thead className="bg-gray-50">
                <tr>
                  <th scope="col" className="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase">Alumni</th>
                  <th scope="col" className="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase">Total</th>
                  <th scope="col" className="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase">Applied</th>
                  <th scope="col" className="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase">Offered</th>
                  <th scope="col" className="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase">Hired</th>
                  <th scope="col" className="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase">Conversion Rate</th>
                </tr>
              </thead>
              <tbody className="bg-white divide-y divide-gray-200">
                {alumniAggregation.length === 0 && (
                  <tr>
                    <td colSpan={6} className="px-6 py-8 text-center text-gray-500">No alumni data.</td>
                  </tr>
                )}
                {alumniAggregation.map((a) => {
                  const rate = a.total > 0 ? ((a.hired / a.total) * 100).toFixed(1) : '0.0';
                  return (
                    <tr key={a.id}>
                      <td className="px-6 py-4 whitespace-nowrap text-sm text-gray-900">
                        {a.name}
                        <div className="text-xs text-gray-500">{a.email}</div>
                      </td>
                      <td className="px-6 py-4 whitespace-nowrap text-sm text-gray-900">{a.total}</td>
                      <td className="px-6 py-4 whitespace-nowrap text-sm text-gray-500">{a.applied}</td>
                      <td className="px-6 py-4 whitespace-nowrap text-sm text-gray-500">{a.offered}</td>
                      <td className="px-6 py-4 whitespace-nowrap text-sm text-gray-500">{a.hired}</td>
                      <td className="px-6 py-4 whitespace-nowrap text-sm text-gray-900">{rate}%</td>
                    </tr>
                  );
                })}
              </tbody>
            </table>
          </div>
        </div>

        {/* Company Impact */}
        <div className="bg-white rounded-lg shadow overflow-hidden">
          <div className="px-6 py-4 border-b border-gray-200">
            <h2 className="text-lg font-semibold text-gray-800">Company Impact</h2>
          </div>
          <div className="overflow-x-auto">
            <table className="min-w-full divide-y divide-gray-200" data-testid="company-aggregation-table">
              <thead className="bg-gray-50">
                <tr>
                  <th scope="col" className="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase">Company</th>
                  <th scope="col" className="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase">Total</th>
                  <th scope="col" className="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase">Applied</th>
                  <th scope="col" className="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase">Offered</th>
                  <th scope="col" className="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase">Hired</th>
                </tr>
              </thead>
              <tbody className="bg-white divide-y divide-gray-200">
                {companyAggregation.length === 0 && (
                  <tr>
                    <td colSpan={5} className="px-6 py-8 text-center text-gray-500">No company data.</td>
                  </tr>
                )}
                {companyAggregation.map((c) => (
                  <tr key={c.name}>
                    <td className="px-6 py-4 whitespace-nowrap text-sm text-gray-900">{c.name}</td>
                    <td className="px-6 py-4 whitespace-nowrap text-sm text-gray-900">{c.total}</td>
                    <td className="px-6 py-4 whitespace-nowrap text-sm text-gray-500">{c.applied}</td>
                    <td className="px-6 py-4 whitespace-nowrap text-sm text-gray-500">{c.offered}</td>
                    <td className="px-6 py-4 whitespace-nowrap text-sm text-gray-500">{c.hired}</td>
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
