/**
 * PlacementOutcomesTab — FC-OUTCOME-3B
 * Cross-drive placement outcome summary (P1).
 *
 * Source of truth: reports/FC_OUTCOME_3A_PLACEMENT_OUTCOME_DEFINITION_FREEZE.md
 * ForgeRouter V4 — @FounderCTO + @DatabaseRLS + @QAEngineer + @SecurityAudit + @ClaimSafety
 */

import React, { useState, useEffect, useCallback } from 'react';
import { fetchPlacementOutcomeSummary } from '../../api/admin';
import { downloadCSV } from '../../utils/csv';
import logger from '../../utils/logger';
import useDataActionGuard from '../../hooks/useDataActionGuard';

const EMPTY_SUMMARY = {
  total_eligible_students: 0,
  applied_students: 0,
  shortlisted_students: 0,
  interviewed_students: 0,
  offers_received: 0,
  final_placed_students: 0,
  placement_percentage: 0,
  department_wise: [],
  batch_wise: [],
  company_wise: [],
  unplaced_students: [],
};

const FUNNEL_CARDS = [
  { key: 'total_eligible_students', label: 'Eligible Placement Students (Profile-Complete)', color: 'bg-blue-50 text-blue-700' },
  { key: 'applied_students', label: 'Applied Students', color: 'bg-indigo-50 text-indigo-700' },
  { key: 'shortlisted_students', label: 'Shortlisted Students', color: 'bg-purple-50 text-purple-700' },
  { key: 'interviewed_students', label: 'Interviewed Students (Scheduled + Completed)', color: 'bg-slate-50 text-slate-700' },
  { key: 'offers_received', label: 'Students with Offers', color: 'bg-teal-50 text-teal-700' },
  { key: 'final_placed_students', label: 'Final Placed Students', color: 'bg-emerald-50 text-emerald-700' },
];

function SectionTitle({ children }) {
  return <h2 className="text-lg font-semibold text-gray-900 mt-8 mb-3">{children}</h2>;
}

function SimpleTable({ headers, rows, testId }) {
  if (!rows.length) return (
    <div>
      <p className="text-sm text-gray-500">No data for this view.</p>
      <div style={{ fontSize: '13px', marginTop: '4px', color: '#6b7280' }}>
        Placement outcome data will appear here once outcomes are recorded for the selected period.
      </div>
    </div>
  );
  return (
    <div className="overflow-x-auto border border-gray-200 rounded-lg" data-testid={testId}>
      <table className="min-w-full text-sm text-left">
        <thead className="bg-gray-50 text-gray-700 font-medium">
          <tr>
            {headers.map((h) => (
              <th key={h} className="px-4 py-2">{h}</th>
            ))}
          </tr>
        </thead>
        <tbody className="divide-y divide-gray-100">
          {rows.map((row, idx) => (
            <tr key={idx} className="bg-white hover:bg-gray-50">
              {Object.values(row).map((v, i) => (
                <td key={i} className="px-4 py-2">{v ?? 0}</td>
              ))}
            </tr>
          ))}
        </tbody>
      </table>
    </div>
  );
}

export default function PlacementOutcomesTab() {
  const { canExport, blockReason } = useDataActionGuard();
  const [academicYear, setAcademicYear] = useState('');
  const [department, setDepartment] = useState('');
  const [batch, setBatch] = useState('');
  const [data, setData] = useState(EMPTY_SUMMARY);
  const [loading, setLoading] = useState(false);
  const [error, setError] = useState(null);
  const [hasLoaded, setHasLoaded] = useState(false);

  const load = useCallback(async () => {
    setLoading(true);
    setError(null);
    try {
      const result = await fetchPlacementOutcomeSummary({
        academicYear: academicYear || null,
        department: department || null,
        batch: batch || null,
      });
      setData(result || EMPTY_SUMMARY);
    } catch (err) {
      logger.error('Failed to load placement outcome summary', err);
      setError(err?.message || 'Failed to load placement outcomes');
      setData(EMPTY_SUMMARY);
    } finally {
      setLoading(false);
      setHasLoaded(true);
    }
  }, [academicYear, department, batch]);

  // Load once on mount without filters to show institution-wide snapshot
  useEffect(() => {
    load();
  }, [load]);

  const handleExportCSV = () => {
    const dateStr = new Date().toISOString().slice(0, 10);
    const yearSlug = (academicYear || 'all-years').replace(/\s+/g, '_');
    const rows = [];

    rows.push({
      type: 'metadata',
      name: 'Placement Outcome Report',
      eligible: '',
      applied: '',
      shortlisted: '',
      interviewed: '',
      offered: '',
      hired: '',
      unplaced: '',
      percentage: '',
      notes: 'Placement percentages are calculated from the institution’s existing application data using the frozen definitions in FC-OUTCOME-3A. This is an Evidence Preparation Support tool. It is NOT an official NAAC, NBA, NIRF, or AISHE submission, and does not guarantee accreditation readiness or placement outcomes.',
      generated_at: new Date().toISOString(),
    });

    rows.push({
      type: 'metadata',
      name: 'Admin-Only — Evidence Preparation Support',
      eligible: '',
      applied: '',
      shortlisted: '',
      interviewed: '',
      offered: '',
      hired: '',
      unplaced: '',
      percentage: '',
      notes: 'Denominator: approved students with placement_profile_complete = true.',
      generated_at: '',
    });

    rows.push({ type: 'summary', name: 'Eligible Placement Students (Profile-Complete)', eligible: data.total_eligible_students, applied: '', shortlisted: '', interviewed: '', offered: '', hired: '', unplaced: '', percentage: '', notes: '', generated_at: '' });
    rows.push({ type: 'summary', name: 'Applied Students', eligible: '', applied: data.applied_students, shortlisted: '', interviewed: '', offered: '', hired: '', unplaced: '', percentage: '', notes: '', generated_at: '' });
    rows.push({ type: 'summary', name: 'Shortlisted Students', eligible: '', applied: '', shortlisted: data.shortlisted_students, interviewed: '', offered: '', hired: '', unplaced: '', percentage: '', notes: '', generated_at: '' });
    rows.push({ type: 'summary', name: 'Interviewed Students (Scheduled + Completed)', eligible: '', applied: '', shortlisted: '', interviewed: data.interviewed_students, offered: '', hired: '', unplaced: '', percentage: '', notes: '', generated_at: '' });
    rows.push({ type: 'summary', name: 'Students with Offers', eligible: '', applied: '', shortlisted: '', interviewed: '', offered: data.offers_received, hired: '', unplaced: '', percentage: '', notes: '', generated_at: '' });
    rows.push({ type: 'summary', name: 'Final Placed Students', eligible: '', applied: '', shortlisted: '', interviewed: '', offered: '', hired: data.final_placed_students, unplaced: '', percentage: '', notes: '', generated_at: '' });
    rows.push({ type: 'summary', name: 'Unplaced Eligible Students', eligible: '', applied: '', shortlisted: '', interviewed: '', offered: '', hired: '', unplaced: data.unplaced_students, percentage: '', notes: '', generated_at: '' });
    rows.push({ type: 'summary', name: 'Placement Percentage (Placed / Eligible)', eligible: '', applied: '', shortlisted: '', interviewed: '', offered: '', hired: '', unplaced: '', percentage: data.placement_percentage, notes: '', generated_at: '' });

    data.department_wise.forEach((d) => rows.push({
      type: 'department',
      name: d.department,
      eligible: d.eligible,
      applied: d.applied,
      shortlisted: d.shortlisted,
      interviewed: d.interviewed,
      offered: d.offered,
      hired: d.hired,
      unplaced: d.unplaced,
      percentage: d.eligible > 0 ? ((d.hired / d.eligible) * 100).toFixed(1) : '0.0',
      notes: '',
      generated_at: '',
    }));

    data.batch_wise.forEach((b) => rows.push({
      type: 'batch',
      name: b.batch,
      eligible: b.eligible,
      applied: b.applied,
      shortlisted: b.shortlisted,
      interviewed: b.interviewed,
      offered: b.offered,
      hired: b.hired,
      unplaced: b.unplaced,
      percentage: b.eligible > 0 ? ((b.hired / b.eligible) * 100).toFixed(1) : '0.0',
      notes: '',
      generated_at: '',
    }));

    data.company_wise.forEach((c) => rows.push({
      type: 'company',
      name: c.company_name,
      eligible: '',
      applied: '',
      shortlisted: '',
      interviewed: '',
      offered: c.offered,
      hired: c.hired,
      unplaced: '',
      percentage: '',
      notes: 'Offers by Company (Student Count) / Hires by Company (Student Count)',
      generated_at: '',
    }));

    data.unplaced_students.forEach((s) => rows.push({
      type: 'unplaced',
      name: s.full_name,
      eligible: 1,
      applied: '',
      shortlisted: '',
      interviewed: '',
      offered: '',
      hired: '',
      unplaced: 1,
      percentage: '',
      notes: `email:${s.email};department:${s.department};batch:${s.batch}`,
      generated_at: '',
    }));

    downloadCSV(`placement-outcome-report-${yearSlug}-${dateStr}.csv`, rows);
  };

  return (
    <div className="space-y-6" data-testid="placement-outcomes-tab">
      {/* Header / disclaimer */}
      <div className="bg-slate-50 border border-slate-200 rounded-lg p-4 text-sm text-slate-800">
        <p>
          Placement percentages are calculated from the institution’s existing application data using the frozen definitions in FC-OUTCOME-3A.
          This is an Evidence Preparation Support tool. It is NOT an official NAAC, NBA, NIRF, or AISHE submission, and does not guarantee accreditation readiness or placement outcomes.
        </p>
      </div>

      {/* Filters */}
      <div className="bg-white rounded-lg border border-gray-200 p-4">
        <div className="grid grid-cols-1 md:grid-cols-4 gap-4 items-end">
          <div>
            <label className="block text-xs font-medium text-gray-600 mb-1">Academic Year</label>
            <input
              type="text"
              value={academicYear}
              onChange={(e) => setAcademicYear(e.target.value)}
              placeholder="e.g. 2026-27"
              className="w-full px-3 py-2 border border-gray-300 rounded-lg text-sm focus:outline-none focus:ring-2 focus:ring-indigo-500"
              data-testid="placement-year-input"
            />
          </div>
          <div>
            <label className="block text-xs font-medium text-gray-600 mb-1">Department (optional)</label>
            <input
              type="text"
              value={department}
              onChange={(e) => setDepartment(e.target.value)}
              placeholder="All departments"
              className="w-full px-3 py-2 border border-gray-300 rounded-lg text-sm focus:outline-none focus:ring-2 focus:ring-indigo-500"
              data-testid="placement-department-input"
            />
          </div>
          <div>
            <label className="block text-xs font-medium text-gray-600 mb-1">Batch (optional)</label>
            <input
              type="text"
              value={batch}
              onChange={(e) => setBatch(e.target.value)}
              placeholder="All batches"
              className="w-full px-3 py-2 border border-gray-300 rounded-lg text-sm focus:outline-none focus:ring-2 focus:ring-indigo-500"
              data-testid="placement-batch-input"
            />
          </div>
          <div className="flex gap-2">
            <button
              onClick={load}
              disabled={loading}
              className="px-4 py-2 text-sm font-medium text-white bg-indigo-600 hover:bg-indigo-700 rounded-lg disabled:opacity-50"
              data-testid="placement-run-report-btn"
            >
              {loading ? 'Running…' : 'Run Report'}
            </button>
            <button
              onClick={canExport ? handleExportCSV : undefined}
              disabled={loading || !hasLoaded || !canExport}
              title={!canExport ? blockReason : ''}
              className="px-4 py-2 text-sm font-medium text-indigo-700 bg-indigo-50 hover:bg-indigo-100 rounded-lg disabled:opacity-50 disabled:cursor-not-allowed"
              data-testid="placement-export-csv-btn"
            >
              Export CSV
            </button>
          </div>
        </div>
      </div>

      {error && (
        <div className="p-3 bg-red-50 border border-red-200 rounded-lg" data-testid="placement-error-banner">
          <p className="text-sm text-red-600">Error loading placement outcomes: {error}</p>
        </div>
      )}

      {/* Funnel cards */}
      <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-4 gap-4" data-testid="placement-funnel-grid">
        {FUNNEL_CARDS.map((card) => (
          <div
            key={card.key}
            className={`rounded-lg shadow p-5 border border-gray-100 ${card.color}`}
            data-testid={`placement-card-${card.key}`}
          >
            <div className="text-2xl font-bold" data-testid={`placement-value-${card.key}`}>
              {loading ? '…' : Number(data[card.key] || 0).toLocaleString()}
            </div>
            <div className="text-sm font-medium mt-1 opacity-90">{card.label}</div>
          </div>
        ))}
        <div className="rounded-lg shadow p-5 border border-gray-100 bg-gray-50 text-gray-700" data-testid="placement-card-placement_percentage">
          <div className="text-2xl font-bold" data-testid="placement-value-placement_percentage">
            {loading ? '…' : `${Number(data.placement_percentage || 0).toFixed(1)}%`}
          </div>
          <div className="text-sm font-medium mt-1 opacity-90">Placement Percentage (Placed / Eligible)</div>
        </div>
      </div>

      {/* Drill-down tables */}
      <SectionTitle>Department-Wise Placement</SectionTitle>
      <SimpleTable
        testId="placement-department-table"
        headers={['Department', 'Eligible', 'Applied', 'Shortlisted', 'Interviewed', 'Offered', 'Hired', 'Unplaced']}
        rows={data.department_wise.map((d) => ({
          department: d.department,
          eligible: d.eligible,
          applied: d.applied,
          shortlisted: d.shortlisted,
          interviewed: d.interviewed,
          offered: d.offered,
          hired: d.hired,
          unplaced: d.unplaced,
        }))}
      />

      <SectionTitle>Batch-Wise Placement</SectionTitle>
      <SimpleTable
        testId="placement-batch-table"
        headers={['Batch', 'Eligible', 'Applied', 'Shortlisted', 'Interviewed', 'Offered', 'Hired', 'Unplaced']}
        rows={data.batch_wise.map((b) => ({
          batch: b.batch,
          eligible: b.eligible,
          applied: b.applied,
          shortlisted: b.shortlisted,
          interviewed: b.interviewed,
          offered: b.offered,
          hired: b.hired,
          unplaced: b.unplaced,
        }))}
      />

      <SectionTitle>Company-Wise Offers & Hires</SectionTitle>
      <SimpleTable
        testId="placement-company-table"
        headers={['Company', 'Offers by Company (Student Count)', 'Hires by Company (Student Count)']}
        rows={data.company_wise.map((c) => ({
          company: c.company_name,
          offered: c.offered,
          hired: c.hired,
        }))}
      />

      <SectionTitle>Unplaced Eligible Students</SectionTitle>
      <SimpleTable
        testId="placement-unplaced-table"
        headers={['Name', 'Email', 'Department', 'Batch']}
        rows={data.unplaced_students.map((s) => ({
          name: s.full_name,
          email: s.email,
          department: s.department,
          batch: s.batch,
        }))}
      />
    </div>
  );
}
