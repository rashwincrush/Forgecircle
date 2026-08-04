/**
 * AccreditationReportsPage — Unified NIRF/NAAC accreditation reports.
 *
 * CIRCLE-1115: /placement-staff/accreditation-reports route
 * CIRCLE-1116: Report type selector + filters
 *
 * Combines NIRFPlacementReport and NAACAlumniOutcomeReport into a single
 * page with a report type selector and academic year filter.
 */

import React, { useState, lazy, Suspense } from 'react';
import { DocumentChartBarIcon } from '@heroicons/react/24/outline';

const NIRFPlacementReport = lazy(() => import('../Dashboard/NIRFPlacementReport'));
const NAACAlumniOutcomeReport = lazy(() => import('../Dashboard/NAACAlumniOutcomeReport'));

const REPORT_TYPES = [
  { key: 'nirf', label: 'NIRF Placement Report', description: 'Placement percentages, employment rates, higher studies counts per department' },
  { key: 'naac', label: 'NAAC Alumni Outcome Report', description: 'Alumni employment rates, LinkedIn connectivity, mentorship engagement' },
];

export default function AccreditationReportsPage() {
  const [reportType, setReportType] = useState('nirf');
  const [academicYear, setAcademicYear] = useState('2026');

  return (
    <div className="p-4 md:p-6 max-w-6xl mx-auto">
      <div className="mb-6">
        <h1 className="text-2xl font-bold text-slate-900 flex items-center gap-2">
          <DocumentChartBarIcon className="w-7 h-7 text-blue-600" />
          Accreditation Reports
        </h1>
        <p className="mt-1 text-sm text-slate-600">
          Generate NIRF and NAAC compliance reports with regulatory data formats.
        </p>
      </div>

      {/* Report type selector */}
      <div className="mb-6">
        <label className="block text-sm font-medium text-slate-700 mb-2">Report Type</label>
        <div className="grid grid-cols-1 md:grid-cols-2 gap-4">
          {REPORT_TYPES.map((rt) => (
            <button
              key={rt.key}
              onClick={() => setReportType(rt.key)}
              className={`text-left rounded-lg border p-4 transition-colors ${
                reportType === rt.key
                  ? 'border-blue-500 bg-blue-50 ring-2 ring-blue-200'
                  : 'border-slate-200 bg-white hover:border-slate-300'
              }`}
            >
              <div className="text-sm font-semibold text-slate-900">{rt.label}</div>
              <div className="text-xs text-slate-500 mt-1">{rt.description}</div>
            </button>
          ))}
        </div>
      </div>

      {/* Filters */}
      <div className="mb-6 flex items-center gap-4">
        <div>
          <label className="block text-xs font-medium text-slate-500 uppercase mb-1">Academic Year</label>
          <select
            value={academicYear}
            onChange={(e) => setAcademicYear(e.target.value)}
            className="rounded-lg border border-slate-300 px-3 py-1.5 text-sm"
          >
            <option value="2026">2026</option>
            <option value="2025">2025</option>
            <option value="2024">2024</option>
            <option value="2023">2023</option>
          </select>
        </div>
      </div>

      {/* Report content */}
      <Suspense fallback={<div className="p-6 text-sm text-slate-500">Loading report…</div>}>
        {reportType === 'nirf' && <NIRFPlacementReport academicYear={academicYear} />}
        {reportType === 'naac' && <NAACAlumniOutcomeReport academicYear={academicYear} />}
      </Suspense>
    </div>
  );
}
