/**
 * AdminPlacementReportsPage -- Tabbed placement reports
 * Reuses existing tables (Phase 3B)
 * FADOS V4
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
import PlacementFeatureGate from '../../Placement/PlacementFeatureGate';

const TABS = [
  { key: 'overview', label: 'Overview' },
  { key: 'department', label: 'By Department' },
  { key: 'batch', label: 'By Batch' },
  { key: 'company', label: 'By Company' },
  { key: 'offers', label: 'Offers' },
  { key: 'unplaced', label: 'Unplaced Students' },
  { key: 'referrals', label: 'Referrals' },
];

export default function AdminPlacementReportsPage() {
  const { id } = useParams();
  const { showError } = useNotification();
  const [drive, setDrive] = useState(null);
  const [activeTab, setActiveTab] = useState('overview');
  const [loading, setLoading] = useState(true);
  const [data, setData] = useState({});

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

  const renderOverview = () => {
    const summary = data.overview?.[0] || {};
    const cards = [
      { label: 'Total Jobs', value: summary.total_jobs || 0 },
      { label: 'Total Applications', value: summary.total_applications || 0 },
      { label: 'Shortlisted', value: summary.total_shortlisted || 0 },
      { label: 'Offers', value: summary.total_offers || 0 },
      { label: 'Hired', value: summary.total_hired || 0 },
    ];
    return (
      <div className="grid grid-cols-2 md:grid-cols-5 gap-4">
        {cards.map((c) => (
          <div key={c.label} className="bg-white rounded-lg shadow p-4 text-center">
            <div className="text-2xl font-bold text-ocean-600">{c.value}</div>
            <div className="text-sm text-gray-500">{c.label}</div>
          </div>
        ))}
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
                <td colSpan={columns.length} className="px-6 py-8 text-center text-gray-500">No data available.</td>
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

  return (
    <PlacementFeatureGate>
      <div className="container mx-auto p-4 space-y-6">
        <div className="flex justify-between items-center mb-6">
          <div>
            <h1 className="text-2xl font-bold">Reports</h1>
            {drive && <p className="text-sm text-gray-600">{drive.title}</p>}
          </div>
          <div className="space-x-2">
            <Link to={`/admin/placement-drives/${id}`} className="text-gray-600 hover:text-gray-900">← Back</Link>
          </div>
        </div>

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
