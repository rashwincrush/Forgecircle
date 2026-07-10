/**
 * OutcomeEvidenceCenterPage — FC-OUTCOME-2-P0 / FC-OUTCOME-3B
 * Tabbed admin evidence center containing:
 *   - Leadership Summary Dashboard (8 frozen P0 metrics)
 *   - Placement Outcomes (11 frozen P1 placement metrics)
 *
 * Source of truth:
 *   - reports/FC_OUTCOME_2A_METRIC_DEFINITION_FREEZE.md
 *   - reports/FC_OUTCOME_3A_PLACEMENT_OUTCOME_DEFINITION_FREEZE.md
 * FADOS V4 — @FounderCTO + @DatabaseRLS + @QAEngineer + @SecurityAudit + @ClaimSafety
 */

import React, { useState, useEffect, useCallback } from 'react';
import { useAuth } from '../../contexts/AuthContext';
import { fetchOutcomeLeadershipSummary } from '../../api/admin';
import { downloadCSV } from '../../utils/csv';
import logger from '../../utils/logger';
import PlacementOutcomesTab from './PlacementOutcomesTab';

// Frozen metric definitions (FC-OUTCOME-2A Section 2)
const P0_METRICS = [
  { key: 'total_alumni', label: 'Total Approved Alumni', description: 'Approved, non-deleted alumni profiles.', format: 'int' },
  { key: 'verified_alumni', label: 'Verified Alumni (Approval-Based)', description: 'For MVP, verified = approved. No separate identity-verification flag exists.', format: 'int' },
  { key: 'active_mentorships', label: 'Active Mentorships', description: 'Mentorship relationships with status = active.', format: 'int' },
  { key: 'jobs_posted', label: 'Active Approved Jobs', description: 'Jobs with status = active AND approval_status = approved.', format: 'int' },
  { key: 'events_published', label: 'Published Approved Events', description: 'Events with status = published AND approval_status = approved.', format: 'int' },
  { key: 'verified_donation_total', label: 'Verified Donations (Admin-Verified + Confirmed)', description: 'SUM(amount) where status IN (admin_verified, confirmed). Excludes pending, failed, refunded.', format: 'currency' },
  { key: 'donor_count', label: 'Verified Donors', description: 'DISTINCT contributors with admin_verified or confirmed contributions.', format: 'int' },
  { key: 'mentor_sessions_completed', label: 'Completed Mentor Sessions', description: 'Mentorship sessions with status = completed.', format: 'int' },
];

function formatValue(value, format) {
  if (value === null || value === undefined) return '0';
  if (format === 'currency') {
    const num = Number(value) || 0;
    return `₹${num.toLocaleString('en-IN')}`;
  }
  return Number(value).toLocaleString();
}

function LeadershipSummaryTab() {
  const [metrics, setMetrics] = useState(null);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState(null);

  const loadSummary = useCallback(async () => {
    setLoading(true);
    setError(null);
    try {
      const { data, error: rpcError } = await fetchOutcomeLeadershipSummary();
      if (rpcError) throw rpcError;
      setMetrics(data);
    } catch (err) {
      logger.error('Failed to load outcome leadership summary', err);
      setError(err?.message || 'Failed to load metrics');
      setMetrics(null);
    } finally {
      setLoading(false);
    }
  }, []);

  useEffect(() => {
    loadSummary();
  }, [loadSummary]);

  const handleExportCSV = () => {
    const dateStr = new Date().toISOString().slice(0, 10);
    const rows = P0_METRICS.map((m) => ({
      metric: m.key,
      label: m.label,
      value: metrics ? formatValue(metrics[m.key], m.format) : '0',
      definition: m.description,
      generated_at: new Date().toISOString(),
    }));
    downloadCSV(`outcome-report-leadership-${dateStr}.csv`, rows);
  };

  const displayMetrics = metrics || P0_METRICS.reduce((acc, m) => {
    acc[m.key] = 0;
    return acc;
  }, {});

  return (
    <div className="space-y-6">
      {/* Header */}
      <div className="flex flex-wrap justify-between items-start gap-4">
        <div>
          <h2 className="text-xl font-bold text-gray-900">Leadership Summary</h2>
          <p className="text-sm text-gray-600 mt-1">
            8 frozen P0 metrics (lifetime / point-in-time).
          </p>
          <p className="text-xs text-gray-400 mt-1">
            Admin-Only — Evidence Preparation Support
          </p>
        </div>
        <div className="flex gap-2">
          <button
            onClick={handleExportCSV}
            disabled={loading}
            className="px-4 py-2 min-h-[44px] text-sm font-medium text-white bg-ocean-600 hover:bg-ocean-700 rounded-lg disabled:opacity-50"
            data-testid="outcome-export-csv-btn"
          >
            Export CSV
          </button>
          <button
            onClick={loadSummary}
            disabled={loading}
            className="px-4 py-2 min-h-[44px] text-sm font-medium text-ocean-700 bg-ocean-50 hover:bg-ocean-100 rounded-lg disabled:opacity-50"
            data-testid="outcome-refresh-btn"
          >
            {loading ? 'Refreshing...' : 'Refresh'}
          </button>
        </div>
      </div>

      {/* Error banner */}
      {error && (
        <div className="p-3 bg-red-50 border border-red-200 rounded-lg" data-testid="outcome-error-banner">
          <p className="text-sm text-red-600">Error loading metrics: {error}</p>
          <p className="text-xs text-red-400 mt-1">Showing zero-filled values. Click Refresh to retry.</p>
        </div>
      )}

      {/* KPI Cards */}
      <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-4 gap-4" data-testid="outcome-kpi-grid">
        {P0_METRICS.map((metric) => (
          <div
            key={metric.key}
            className="bg-white rounded-lg shadow p-5 border border-gray-100"
            data-testid={`outcome-card-${metric.key}`}
          >
            <div className="text-2xl font-bold text-ocean-600" data-testid={`outcome-value-${metric.key}`}>
              {loading ? '…' : formatValue(displayMetrics[metric.key], metric.format)}
            </div>
            <div className="text-sm font-medium text-gray-700 mt-1">{metric.label}</div>
            <div className="text-xs text-gray-400 mt-1">{metric.description}</div>
          </div>
        ))}
      </div>

      {/* Footer disclaimer */}
      <div className="text-xs text-gray-400 border-t border-gray-100 pt-4">
        <p>
          Metrics are lifetime / point-in-time counts as defined in the FC-OUTCOME-2A Metric Definition Freeze.
          This is an Evidence Preparation Support tool. It is NOT an official NAAC, NBA, NIRF, or AISHE submission,
          and does not guarantee accreditation readiness.
        </p>
      </div>
    </div>
  );
}

export default function OutcomeEvidenceCenterPage() {
  const { userRole } = useAuth();
  const canViewLeadership = userRole === 'admin' || userRole === 'super_admin';
  const [activeTab, setActiveTab] = useState(canViewLeadership ? 'leadership' : 'placement');

  // If role changes after mount, switch to the only available tab for placement officers
  useEffect(() => {
    if (!canViewLeadership && activeTab === 'leadership') {
      setActiveTab('placement');
    }
  }, [canViewLeadership, activeTab]);

  return (
    <div className="container mx-auto p-4 space-y-6" data-testid="outcome-evidence-center">
      <div>
        <h1 className="text-2xl font-bold text-gray-900">Outcome Evidence Center</h1>
        <p className="text-sm text-gray-600 mt-1">
          Evidence preparation support for institutional outcomes.
        </p>
      </div>

      {canViewLeadership && (
        <div className="border-b border-gray-200">
          <nav className="-mb-px flex gap-6" aria-label="Tabs">
            <button
              onClick={() => setActiveTab('leadership')}
              role="tab"
              aria-selected={activeTab === 'leadership'}
              aria-controls="panel-leadership"
              id="tab-leadership"
              className={`whitespace-nowrap min-h-[44px] py-2 px-1 border-b-2 text-sm font-medium ${
                activeTab === 'leadership'
                  ? 'border-ocean-500 text-ocean-600'
                  : 'border-transparent text-gray-500 hover:text-gray-700 hover:border-gray-300'
              }`}
              data-testid="tab-leadership-summary"
            >
              Leadership Summary
            </button>
            <button
              onClick={() => setActiveTab('placement')}
              role="tab"
              aria-selected={activeTab === 'placement'}
              aria-controls="panel-placement"
              id="tab-placement"
              className={`whitespace-nowrap min-h-[44px] py-2 px-1 border-b-2 text-sm font-medium ${
                activeTab === 'placement'
                  ? 'border-ocean-500 text-ocean-600'
                  : 'border-transparent text-gray-500 hover:text-gray-700 hover:border-gray-300'
              }`}
              data-testid="tab-placement-outcomes"
            >
              Placement Outcomes
            </button>
          </nav>
        </div>
      )}

      <div className="py-2" role="tabpanel" id={`panel-${activeTab}`} aria-labelledby={`tab-${activeTab}`}>
        {activeTab === 'leadership' && canViewLeadership && <LeadershipSummaryTab />}
        {(activeTab === 'placement' || !canViewLeadership) && <PlacementOutcomesTab />}
      </div>
    </div>
  );
}
