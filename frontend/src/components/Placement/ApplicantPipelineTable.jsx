/**
 * ApplicantPipelineTable — Reusable table for drive applicants with actions
 * FADOS V4 Phase 2
 */

import React, { useState } from 'react';
import { PLACEMENT_STATUSES, validateManualOverride } from '../../utils/placementValidation';

const STATUS_LABELS = {
  applied: 'Applied',
  in_review: 'Under Review',
  shortlisted: 'Shortlisted',
  interview_scheduled: 'Interview Scheduled',
  interview_completed: 'Interview Completed',
  offered: 'Offered',
  hired: 'Hired',
  rejected: 'Rejected',
  withdrawn: 'Withdrawn',
};

const STATUS_BADGE = {
  applied: 'bg-gray-100 text-gray-800',
  in_review: 'bg-yellow-100 text-yellow-800',
  shortlisted: 'bg-indigo-100 text-indigo-800',
  interview_scheduled: 'bg-purple-100 text-purple-800',
  interview_completed: 'bg-blue-100 text-blue-800',
  offered: 'bg-green-100 text-green-800',
  hired: 'bg-emerald-100 text-emerald-800',
  rejected: 'bg-red-100 text-red-800',
  withdrawn: 'bg-gray-100 text-gray-500',
};

export default function ApplicantPipelineTable({
  applicants,
  jobs,
  onStatusChange,
  onScheduleInterview,
  onRecordFeedback,
  onOverrideEligibility,
  onMakeOffer,
  loadingIds,
  readOnly,
}) {
  const [statusFilter, setStatusFilter] = useState('all');
  const [search, setSearch] = useState('');
  const [rejectModal, setRejectModal] = useState(null);
  const [rejectReason, setRejectReason] = useState('');
  const [overrideModal, setOverrideModal] = useState(null);
  const [overrideReason, setOverrideReason] = useState('');
  const [overrideEligible, setOverrideEligible] = useState(true);
  const [overrideErrors, setOverrideErrors] = useState({});

  const filtered = applicants.filter((a) => {
    const matchesStatus = statusFilter === 'all' || a.placement_status === statusFilter;
    const term = search.toLowerCase();
    const matchesSearch =
      !term ||
      (a.applicant_name || '').toLowerCase().includes(term) ||
      (a.applicant_email || '').toLowerCase().includes(term) ||
      (a.applicant_department || '').toLowerCase().includes(term) ||
      (a.job_title || '').toLowerCase().includes(term);
    return matchesStatus && matchesSearch;
  });

  const openReject = (app) => {
    setRejectModal(app);
    setRejectReason('');
  };

  const confirmReject = () => {
    if (!rejectModal || !rejectReason.trim()) return;
    onStatusChange(rejectModal.application_id, 'rejected', rejectReason.trim());
    setRejectModal(null);
    setRejectReason('');
  };

  const openOverride = (app) => {
    setOverrideModal(app);
    setOverrideReason('');
    setOverrideEligible(true);
    setOverrideErrors({});
  };

  const confirmOverride = () => {
    if (!overrideModal) return;
    const { isValid, errors } = validateManualOverride(overrideReason, overrideEligible);
    if (!isValid) {
      setOverrideErrors(errors);
      return;
    }
    onOverrideEligibility(overrideModal.application_id, overrideEligible, overrideReason.trim());
    setOverrideModal(null);
    setOverrideReason('');
  };

  const statusBadge = (status) => (
    <span className={`px-2 py-1 rounded-full text-xs font-medium capitalize ${STATUS_BADGE[status] || 'bg-gray-100 text-gray-800'}`}>
      {STATUS_LABELS[status] || status}
    </span>
  );

  return (
    <div className="space-y-4">
      <div className="flex flex-col md:flex-row md:justify-between md:items-center gap-3">
        <input
          type="text"
          placeholder="Search applicants..."
          value={search}
          onChange={(e) => setSearch(e.target.value)}
          className="rounded-md border-gray-300 shadow-sm focus:border-indigo-500 focus:ring-indigo-500 sm:text-sm"
          data-testid="applicant-search"
        />
        <select
          value={statusFilter}
          onChange={(e) => setStatusFilter(e.target.value)}
          className="rounded-md border-gray-300 shadow-sm focus:border-indigo-500 focus:ring-indigo-500 sm:text-sm"
          data-testid="applicant-status-filter"
        >
          <option value="all">All statuses</option>
          {PLACEMENT_STATUSES.map((s) => (
            <option key={s} value={s}>{STATUS_LABELS[s]}</option>
          ))}
        </select>
      </div>

      <div className="bg-white rounded-lg shadow overflow-hidden">
        <div className="overflow-x-auto">
          <table className="min-w-full divide-y divide-gray-200">
            <thead className="bg-gray-50">
              <tr>
                <th className="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase tracking-wider">Student</th>
                <th className="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase tracking-wider">Job</th>
                <th className="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase tracking-wider">Dept / Batch</th>
                <th className="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase tracking-wider">CGPA / Backlog</th>
                <th className="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase tracking-wider">Status</th>
                <th className="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase tracking-wider">Eligible</th>
                <th className="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase tracking-wider">Actions</th>
              </tr>
            </thead>
            <tbody className="bg-white divide-y divide-gray-200">
              {filtered.length === 0 && (
                <tr>
                  <td colSpan={7} className="px-6 py-8 text-center text-gray-500">
                    No applicants found.
                  </td>
                </tr>
              )}
              {filtered.map((app) => (
                <tr key={app.application_id}>
                  <td className="px-6 py-4 whitespace-nowrap">
                    <div className="text-sm font-medium text-gray-900">{app.applicant_name || '—'}</div>
                    <div className="text-xs text-gray-500">{app.applicant_email}</div>
                  </td>
                  <td className="px-6 py-4 whitespace-nowrap text-sm text-gray-500">{app.job_title || '—'}</td>
                  <td className="px-6 py-4 whitespace-nowrap text-sm text-gray-500">
                    {app.applicant_department || '—'} / {app.applicant_batch || '—'}
                  </td>
                  <td className="px-6 py-4 whitespace-nowrap text-sm text-gray-500">
                    {app.cgpa ?? '—'} / {app.backlog_status || '—'}
                  </td>
                  <td className="px-6 py-4 whitespace-nowrap">{statusBadge(app.placement_status)}</td>
                  <td className="px-6 py-4 whitespace-nowrap text-sm text-gray-500">
                    {app.is_eligible ? 'Yes' : 'No'}
                  </td>
                  <td className="px-6 py-4 whitespace-nowrap text-sm font-medium space-x-2">
                    {!readOnly && (
                      <>
                        {app.placement_status === 'applied' && (
                          <button
                            onClick={() => onStatusChange(app.application_id, 'in_review')}
                            disabled={loadingIds.has(app.application_id)}
                            className="text-indigo-600 hover:text-indigo-900"
                            data-testid={`action-in-review-${app.application_id}`}
                          >
                            Review
                          </button>
                        )}
                        {app.placement_status === 'in_review' && (
                          <button
                            onClick={() => onStatusChange(app.application_id, 'shortlisted')}
                            disabled={loadingIds.has(app.application_id)}
                            className="text-indigo-600 hover:text-indigo-900"
                            data-testid={`action-shortlist-${app.application_id}`}
                          >
                            Shortlist
                          </button>
                        )}
                        {(app.placement_status === 'shortlisted' || app.placement_status === 'interview_completed') && (
                          <button
                            onClick={() => onScheduleInterview(app)}
                            disabled={loadingIds.has(app.application_id)}
                            className="text-purple-600 hover:text-purple-900"
                            data-testid={`action-schedule-${app.application_id}`}
                          >
                            Schedule
                          </button>
                        )}
                        {(app.placement_status === 'interview_scheduled' || app.placement_status === 'interview_completed') && (
                          <button
                            onClick={() => onRecordFeedback(app)}
                            disabled={loadingIds.has(app.application_id)}
                            className="text-blue-600 hover:text-blue-900"
                            data-testid={`action-feedback-${app.application_id}`}
                          >
                            Feedback
                          </button>
                        )}
                        {app.placement_status === 'interview_completed' && (
                          <button
                            onClick={() => onMakeOffer && onMakeOffer(app)}
                            disabled={loadingIds.has(app.application_id)}
                            className="text-green-600 hover:text-green-900"
                            data-testid={`action-offer-${app.application_id}`}
                          >
                            Offer
                          </button>
                        )}
                        {app.placement_status !== 'rejected' && app.placement_status !== 'withdrawn' && (
                          <button
                            onClick={() => openReject(app)}
                            disabled={loadingIds.has(app.application_id)}
                            className="text-red-600 hover:text-red-900"
                            data-testid={`action-reject-${app.application_id}`}
                          >
                            Reject
                          </button>
                        )}
                        <button
                          onClick={() => openOverride(app)}
                          disabled={loadingIds.has(app.application_id)}
                          className="text-gray-600 hover:text-gray-900"
                          data-testid={`action-override-${app.application_id}`}
                        >
                          Override
                        </button>
                      </>
                    )}
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      </div>

      {rejectModal && (
        <div className="fixed inset-0 bg-black bg-opacity-50 flex items-center justify-center z-50">
          <div className="bg-white rounded-lg shadow p-6 w-full max-w-md">
            <h3 className="text-lg font-semibold mb-4">Reject Applicant</h3>
            <p className="text-sm text-gray-600 mb-4">
              {rejectModal.applicant_name || rejectModal.applicant_email}
            </p>
            <textarea
              value={rejectReason}
              onChange={(e) => setRejectReason(e.target.value)}
              placeholder="Rejection reason (required)"
              rows={4}
              className="w-full rounded-md border-gray-300 shadow-sm focus:border-indigo-500 focus:ring-indigo-500 sm:text-sm"
              data-testid="reject-reason-input"
            />
            <div className="flex justify-end space-x-3 mt-4">
              <button
                onClick={() => setRejectModal(null)}
                className="px-4 py-2 border border-gray-300 rounded-md text-sm font-medium text-gray-700 bg-white hover:bg-gray-50"
              >
                Cancel
              </button>
              <button
                onClick={confirmReject}
                disabled={!rejectReason.trim()}
                className="px-4 py-2 border border-transparent rounded-md shadow-sm text-sm font-medium text-white bg-red-600 hover:bg-red-700 disabled:opacity-50"
                data-testid="reject-confirm"
              >
                Reject
              </button>
            </div>
          </div>
        </div>
      )}

      {overrideModal && (
        <div className="fixed inset-0 bg-black bg-opacity-50 flex items-center justify-center z-50">
          <div className="bg-white rounded-lg shadow p-6 w-full max-w-md">
            <h3 className="text-lg font-semibold mb-4">Manual Eligibility Override</h3>
            <p className="text-sm text-gray-600 mb-4">
              {overrideModal.applicant_name || overrideModal.applicant_email}
            </p>
            <div className="mb-4">
              <label className="block text-sm font-medium text-gray-700 mb-1">Override to</label>
              <div className="flex space-x-4">
                <label className="flex items-center">
                  <input
                    type="radio"
                    checked={overrideEligible}
                    onChange={() => setOverrideEligible(true)}
                    className="text-indigo-600 focus:ring-indigo-500"
                  />
                  <span className="ml-2 text-sm">Eligible</span>
                </label>
                <label className="flex items-center">
                  <input
                    type="radio"
                    checked={!overrideEligible}
                    onChange={() => setOverrideEligible(false)}
                    className="text-indigo-600 focus:ring-indigo-500"
                  />
                  <span className="ml-2 text-sm">Not eligible</span>
                </label>
              </div>
            </div>
            <textarea
              value={overrideReason}
              onChange={(e) => setOverrideReason(e.target.value)}
              placeholder="Reason for override (required, min 10 chars)"
              rows={4}
              className="w-full rounded-md border-gray-300 shadow-sm focus:border-indigo-500 focus:ring-indigo-500 sm:text-sm"
              data-testid="override-reason-input"
            />
            {overrideErrors.reason && <p className="text-sm text-red-600 mt-1">{overrideErrors.reason}</p>}
            <div className="flex justify-end space-x-3 mt-4">
              <button
                onClick={() => setOverrideModal(null)}
                className="px-4 py-2 border border-gray-300 rounded-md text-sm font-medium text-gray-700 bg-white hover:bg-gray-50"
              >
                Cancel
              </button>
              <button
                onClick={confirmOverride}
                className="px-4 py-2 border border-transparent rounded-md shadow-sm text-sm font-medium text-white bg-indigo-600 hover:bg-indigo-700"
                data-testid="override-confirm"
              >
                Save Override
              </button>
            </div>
          </div>
        </div>
      )}
    </div>
  );
}
