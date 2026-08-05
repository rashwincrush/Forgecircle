/**
 * AdminPlacementReportsPage -- Tabbed placement reports
 * Reuses existing tables (Phase 3B)
 * ForgeRouter V4
 */

import React, { useEffect, useState, useCallback } from 'react';
import { useParams, Link } from 'react-router-dom';
import {
  fetchPlacementDrive,
  fetchPlacementDriveSummary,
  fetchDepartmentPlacementReport,
  fetchBatchPlacementReport,
  fetchCompanyHiringReport,
  fetchUnplacedStudents,
  fetchOfferStatusReport,
  fetchAdminReferralImpact,
} from '../../../api/placementApi';
import { useNotification } from '../../../hooks/useNotification';
import { downloadCSV } from '../../../utils/csv';
import useDataActionGuard from '../../../hooks/useDataActionGuard';
import PlacementFeatureGate from '../../Placement/PlacementFeatureGate';
import { usePermissions } from '../../../hooks/usePermissions';

const TABS = [
  { key: 'overview', label: 'Overview' },
  { key: 'department', label: 'By Department' },
  { key: 'batch', label: 'By Batch' },
  { key: 'company', label: 'By Company' },
  { key: 'offers', label: 'Offers' },
  { key: 'unplaced', label: 'Unplaced Students' },
  { key: 'referrals', label: 'Referrals' },
];

export default function AdminPlacementReportsPage({ embedded = false }) {
  const { id } = useParams();
  const { showError } = useNotification();
  const { canExport, blockReason } = useDataActionGuard();
  const [drive, setDrive] = useState(null);
  const [activeTab, setActiveTab] = useState('overview');
  const [loading, setLoading] = useState(true);
  const [data, setData] = useState({});
  const [showCompare, setShowCompare] = useState(false);
  const [compareYear1, setCompareYear1] = useState('');
  const [compareYear2, setCompareYear2] = useState('');
  const [compareMessage, setCompareMessage] = useState('');

  const loadTabData = useCallback(async (tab) => {
    setLoading(true);
    let result;
    try {
      switch (tab) {
        case 'overview':
          result = await fetchPlacementDriveSummary(id);
          break;
        case 'department':
          result = await fetchDepartmentPlacementReport(id);
          break;
        case 'batch':
          result = await fetchBatchPlacementReport(id);
          break;
        case 'company':
          result = await fetchCompanyHiringReport(id);
          break;
        case 'offers':
          result = await fetchOfferStatusReport(id);
          break;
        case 'unplaced':
          result = await fetchUnplacedStudents(id);
          break;
        case 'referrals':
          result = await fetchAdminReferralImpact(id);
          break;
        default:
          result = { data: null, error: null };
      }
      if (result.error) {
        showError(`Failed to load ${tab} report: ${result.error.message}`);
      } else {
        setData((prev) => ({ ...prev, [tab]: result.data }));
      }
    } catch (err) {
      showError(`Error loading ${tab}: ${err.message}`);
    } finally {
      setLoading(false);
    }
  }, [id, showError]);

  useEffect(() => {
    const loadDrive = async () => {
      const { data, error } = await fetchPlacementDrive(id);
      if (error) {
        showError('Failed to load drive');
      } else {
        setDrive(data);
      }
    };
    loadDrive();
    loadTabData('overview');
  }, [id, showError, loadTabData]);

  useEffect(() => {
    if (!data[activeTab]) {
      loadTabData(activeTab);
    }
  }, [activeTab, data, loadTabData]);

  const handleExportCSV = () => {
    const date = new Date().toISOString().slice(0, 10);
    const filename = `placement-report-${activeTab}-${date}.csv`;
    let rows = [];
    if (activeTab === 'overview') {
      const summary = data.overview?.[0] || {};
      rows = [
        { Metric: 'Total Jobs', Value: summary.total_jobs || 0 },
        { Metric: 'Total Applications', Value: summary.total_applications || 0 },
        { Metric: 'Shortlisted', Value: summary.total_shortlisted || 0 },
        { Metric: 'Offers', Value: summary.total_offers || 0 },
        { Metric: 'Hired', Value: summary.total_hired || 0 },
      ];
    } else {
      rows = data[activeTab] || [];
    }
    if (!rows.length) {
      showError('No data available to export for this tab.');
      return;
    }
    downloadCSV(filename, rows);
  };

  const handleCompareYears = () => {
    setCompareMessage('Year-over-year comparison requires multiple years of data. Current year data is shown above.');
  };

  const renderOverview = () => {
    const summary = data.overview?.[0] || {};
    const cards = [
      { label: 'Total Jobs', value: summary.total_jobs || 0, tab: null },
      { label: 'Total Applications', value: summary.total_applications || 0, tab: 'offers' },
      { label: 'Shortlisted', value: summary.total_shortlisted || 0, tab: 'offers' },
      { label: 'Offers', value: summary.total_offers || 0, tab: 'offers' },
      { label: 'Hired', value: summary.total_hired || 0, tab: 'offers' },
    ];
    const totalApps = summary.total_applications || 0;
    const funnel = [
      { label: 'Total Applications', value: summary.total_applications || 0, color: 'bg-ocean-500' },
      { label: 'Shortlisted', value: summary.total_shortlisted || 0, color: 'bg-indigo-500' },
      { label: 'Offers', value: summary.total_offers || 0, color: 'bg-indigo-600' },
      { label: 'Hired', value: summary.total_hired || 0, color: 'bg-ocean-700' },
    ];
    return (
      <div className="space-y-6">
        <div className="grid grid-cols-2 md:grid-cols-5 gap-4">
          {cards.map((c) => (
            <div
              key={c.label}
              onClick={c.tab ? () => setActiveTab(c.tab) : undefined}
              className={`bg-white rounded-lg shadow p-4 text-center transition ${
                c.tab ? 'cursor-pointer hover:shadow-md hover:ring-2 hover:ring-ocean-300' : ''
              }`}
              data-testid={`overview-card-${c.label.toLowerCase().replace(/\s+/g, '-')}`}
            >
              <div className="text-2xl font-bold text-ocean-600">{c.value}</div>
              <div className="text-sm text-gray-500">{c.label}</div>
            </div>
          ))}
        </div>

        <div className="bg-white rounded-lg shadow p-6">
          <h2 className="text-lg font-semibold text-gray-800 mb-4">Placement Funnel</h2>
          <div className="space-y-3">
            {funnel.map((f) => {
              const pct = totalApps > 0 ? Math.round((f.value / totalApps) * 100) : 0;
              return (
                <div key={f.label} data-testid={`funnel-bar-${f.label.toLowerCase().replace(/\s+/g, '-')}`}>
                  <div className="flex justify-between text-sm text-gray-600 mb-1">
                    <span>{f.label}</span>
                    <span>{f.value} ({pct}%)</span>
                  </div>
                  <div className="w-full bg-gray-100 rounded-full h-6 overflow-hidden">
                    <div
                      className={`${f.color} h-6 rounded-full flex items-center justify-end pr-2 text-xs text-white font-medium transition-all`}
                      style={{ width: `${Math.max(pct, totalApps > 0 ? 2 : 0)}%` }}
                    >
                      {f.value > 0 && f.value}
                    </div>
                  </div>
                </div>
              );
            })}
          </div>
        </div>
      </div>
    );
  };

  const renderTable = (rows, columns) => (
    <div className="bg-white rounded-lg shadow overflow-hidden">
      <div className="overflow-x-auto">
        <table className="min-w-full divide-y divide-gray-200">
          <thead className="bg-gray-50">
            <tr>
              {columns.map((col) => (
                <th key={col.key} scope="col" className="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase">{col.label}</th>
              ))}
            </tr>
          </thead>
          <tbody className="bg-white divide-y divide-gray-200">
            {(!rows || rows.length === 0) && (
              <tr>
                <td colSpan={columns.length} className="px-6 py-8 text-center text-gray-500">
                  No data available.
                  <div style={{ fontSize: '13px', marginTop: '4px', color: '#6b7280' }}>
                    Reports will appear here once placement data is collected. Try adjusting filters or check back later.
                  </div>
                </td>
              </tr>
            )}
            {rows?.map((row, i) => (
              <tr key={i}>
                {columns.map((col) => (
                  <td key={col.key} className="px-6 py-4 whitespace-nowrap text-sm text-gray-500">
                    {col.format ? col.format(row[col.key], row) : (row[col.key] ?? '—')}
                  </td>
                ))}
              </tr>
            ))}
          </tbody>
        </table>
      </div>
    </div>
  );

  const renderDepartment = () => renderTable(data.department, [
    { key: 'department', label: 'Department' },
    { key: 'total_applications', label: 'Applications' },
    { key: 'total_shortlisted', label: 'Shortlisted' },
    { key: 'total_offered', label: 'Offered' },
    { key: 'total_hired', label: 'Hired' },
  ]);

  const renderBatch = () => renderTable(data.batch, [
    { key: 'batch', label: 'Batch' },
    { key: 'total_applications', label: 'Applications' },
    { key: 'total_shortlisted', label: 'Shortlisted' },
    { key: 'total_offered', label: 'Offered' },
    { key: 'total_hired', label: 'Hired' },
  ]);

  const renderCompany = () => renderTable(data.company, [
    { key: 'company_name', label: 'Company' },
    { key: 'total_jobs', label: 'Jobs' },
    { key: 'total_applications', label: 'Applications' },
    { key: 'total_offered', label: 'Offered' },
    { key: 'total_hired', label: 'Hired' },
  ]);

  const renderOffers = () => renderTable(data.offers, [
    { key: 'applicant', label: 'Student', format: (_, row) => row.applicant?.full_name || '—' },
    { key: 'jobs', label: 'Job', format: (_, row) => row.jobs?.title || '—' },
    { key: 'placement_status', label: 'Status' },
    { key: 'offer_response_status', label: 'Response' },
  ]);

  const renderUnplaced = () => renderTable(data.unplaced, [
    { key: 'full_name', label: 'Name' },
    { key: 'email', label: 'Email' },
    { key: 'department', label: 'Department' },
    { key: 'batch', label: 'Batch' },
    { key: 'cgpa', label: 'CGPA' },
  ]);

  const renderReferrals = () => renderTable(data.referrals, [
    { key: 'sharer', label: 'Alumni', format: (_, row) => row.sharer?.full_name || '—' },
    { key: 'jobs', label: 'Job', format: (_, row) => row.jobs?.title || '—' },
    { key: 'outcome_status', label: 'Outcome' },
    { key: 'converted_to_application_at', label: 'Applied At', format: (v) => v ? new Date(v).toLocaleDateString() : '—' },
  ]);

  const tabContent = {
    overview: renderOverview,
    department: renderDepartment,
    batch: renderBatch,
    company: renderCompany,
    offers: renderOffers,
    unplaced: renderUnplaced,
    referrals: renderReferrals,
  };

  // RCA-A3 fix: Defense-in-depth — verify placement staff role at component level.
  // Placement officers are NOT admins — check isPlacementStaff, not isAdminLike.
  const { isPlacementStaff } = usePermissions();
  if (!isPlacementStaff) {
    return <div className="p-6 text-center text-gray-500">You do not have permission to access this page.</div>;
  }

  return (
    <PlacementFeatureGate>
      <div className={embedded ? 'space-y-6' : 'container mx-auto p-4 space-y-6'}>
        {!embedded && (
          <div className="flex justify-between items-center mb-6">
            <div>
              <h1 className="text-2xl font-bold">Reports</h1>
              {drive && <p className="text-sm text-gray-600">{drive.title}</p>}
            </div>
            <div className="space-x-2 flex items-center">
              <Link to={`/placement-staff/drives/${id}`} className="text-gray-600 hover:text-gray-900">← Back</Link>
              <button
                onClick={canExport ? handleExportCSV : undefined}
                disabled={!canExport}
                title={!canExport ? blockReason : ''}
                data-testid="export-csv-btn"
                className="ml-2 px-3 py-1.5 text-sm font-medium text-white bg-ocean-600 rounded hover:bg-ocean-700 disabled:opacity-50 disabled:cursor-not-allowed"
              >
                Export CSV
              </button>
              <button
                onClick={() => setShowCompare((s) => !s)}
                data-testid="compare-years-btn"
                className="px-3 py-1.5 text-sm font-medium text-ocean-600 border border-ocean-300 rounded hover:bg-ocean-50"
              >
                Compare Years
              </button>
            </div>
          </div>
        )}

        {/* Embedded mode: show export/compare buttons inline */}
        {embedded && (
          <div className="flex flex-wrap items-center gap-2 justify-end">
            <button
              onClick={canExport ? handleExportCSV : undefined}
              disabled={!canExport}
              title={!canExport ? blockReason : ''}
              data-testid="export-csv-btn"
              className="px-3 py-1.5 text-sm font-medium text-white bg-ocean-600 rounded hover:bg-ocean-700 disabled:opacity-50 disabled:cursor-not-allowed"
            >
              Export CSV
            </button>
            <button
              onClick={() => setShowCompare((s) => !s)}
              data-testid="compare-years-btn"
              className="px-3 py-1.5 text-sm font-medium text-ocean-600 border border-ocean-300 rounded hover:bg-ocean-50"
            >
              Compare Years
            </button>
          </div>
        )}

        {showCompare && (
          <div className="bg-white rounded-lg shadow p-4 space-y-3" data-testid="compare-years-panel">
            <div className="flex items-center gap-3">
              <label className="text-sm text-gray-600">Year 1</label>
              <input
                type="number"
                value={compareYear1}
                onChange={(e) => setCompareYear1(e.target.value)}
                placeholder="e.g. 2025"
                data-testid="compare-year1-input"
                className="w-28 px-2 py-1 border border-gray-300 rounded text-sm"
              />
              <label className="text-sm text-gray-600">Year 2</label>
              <input
                type="number"
                value={compareYear2}
                onChange={(e) => setCompareYear2(e.target.value)}
                placeholder="e.g. 2026"
                data-testid="compare-year2-input"
                className="w-28 px-2 py-1 border border-gray-300 rounded text-sm"
              />
              <button
                onClick={handleCompareYears}
                data-testid="compare-submit-btn"
                className="px-3 py-1.5 text-sm font-medium text-white bg-indigo-600 rounded hover:bg-indigo-700"
              >
                Compare
              </button>
            </div>
            {compareMessage && (
              <p className="text-sm text-gray-600" data-testid="compare-message">{compareMessage}</p>
            )}
          </div>
        )}

        <div className="border-b border-gray-200">
          <nav className="-mb-px flex space-x-8" aria-label="Tabs">
            {TABS.map((tab) => (
              <button
                key={tab.key}
                role="tab"
                aria-selected={activeTab === tab.key}
                aria-controls={`panel-${tab.key}`}
                id={`tab-${tab.key}`}
                onClick={() => setActiveTab(tab.key)}
                className={`whitespace-nowrap min-h-[44px] py-4 px-1 border-b-2 font-medium text-sm ${
                  activeTab === tab.key
                    ? 'border-ocean-500 text-ocean-600'
                    : 'border-transparent text-gray-500 hover:text-gray-700 hover:border-gray-300'
                }`}
              >
                {tab.label}
              </button>
            ))}
          </nav>
        </div>

        {loading && (
          <div className="flex justify-center py-8">
            <div className="animate-spin rounded-full h-8 w-8 border-b-2 border-ocean-500"></div>
          </div>
        )}

        {!loading && (
          <div role="tabpanel" id={`panel-${activeTab}`} aria-labelledby={`tab-${activeTab}`}>
            {tabContent[activeTab] && tabContent[activeTab]()}
          </div>
        )}
      </div>
    </PlacementFeatureGate>
  );
}
