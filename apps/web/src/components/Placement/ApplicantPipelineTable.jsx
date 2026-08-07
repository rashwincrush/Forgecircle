/**
 * ApplicantPipelineTable — Reusable table for drive applicants with actions
 * ForgeRouter V4 Phase 2
 *
 * Features:
 *  - Bulk multi-select with bulk action bar (Shortlist / Reject / Schedule)
 *  - URL filter persistence via useSearchParams (statusFilter, search)
 *  - Per-row Email action (mailto + optional onSendEmail template hook)
 *  - Expandable rows with extra applicant details + status timeline
 *  - Auto-populated phone, resume URL, applied date when available
 */

import React, { useState, useMemo, useCallback } from 'react';
import { useSearchParams } from 'react-router-dom';
import {
  ChevronDownIcon,
  ChevronRightIcon,
  EnvelopeIcon,
  DocumentTextIcon,
  PhoneIcon,
  CalendarIcon,
  XMarkIcon,
} from '@heroicons/react/24/outline';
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
  offer_declined: 'Offer Declined',
  withdrawn: 'Withdrawn',
};

const STATUS_BADGE = {
  applied: 'bg-gray-100 text-gray-800',
  in_review: 'bg-slate-100 text-slate-800',
  shortlisted: 'bg-indigo-100 text-indigo-800',
  interview_scheduled: 'bg-purple-100 text-purple-800',
  interview_completed: 'bg-blue-100 text-blue-800',
  offered: 'bg-green-100 text-green-800',
  hired: 'bg-emerald-100 text-emerald-800',
  rejected: 'bg-red-100 text-red-800',
  offer_declined: 'bg-orange-100 text-orange-800',
  withdrawn: 'bg-gray-100 text-gray-500',
};

const formatDate = (value) => {
  if (!value) return '—';
  try {
    const d = new Date(value);
    if (Number.isNaN(d.getTime())) return String(value);
    return d.toLocaleDateString(undefined, { year: 'numeric', month: 'short', day: 'numeric' });
  } catch {
    return String(value);
  }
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
  // New optional props
  onBulkStatusChange,
  onBulkOverrideEligibility,
  onSendEmail,
}) {
  // ── URL filter persistence ───────────────────────────────────────────────
  const [searchParams, setSearchParams] = useSearchParams();
  const initialStatus = searchParams.get('status') || 'all';
  const initialSearch = searchParams.get('q') || '';

  const [statusFilter, setStatusFilter] = useState(initialStatus);
  const [search, setSearch] = useState(initialSearch);

  // Sync filter state -> URL params (non-destructive: preserves other params)
  const syncUrl = useCallback(
    (next) => {
      const params = new URLSearchParams(searchParams);
      if (!next.status || next.status === 'all') params.delete('status');
      else params.set('status', next.status);
      if (!next.search) params.delete('q');
      else params.set('q', next.search);
      setSearchParams(params, { replace: true });
    },
    [searchParams, setSearchParams],
  );

  const handleStatusFilterChange = (e) => {
    const v = e.target.value;
    setStatusFilter(v);
    syncUrl({ status: v, search });
  };

  const handleSearchChange = (e) => {
    const v = e.target.value;
    setSearch(v);
    syncUrl({ status: statusFilter, search: v });
  };

  // ── Selection (bulk ops) ─────────────────────────────────────────────────
  const [selectedIds, setSelectedIds] = useState(() => new Set());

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

  const filteredIds = useMemo(() => filtered.map((a) => a.application_id), [filtered]);
  const allFilteredSelected = filteredIds.length > 0 && filteredIds.every((id) => selectedIds.has(id));
  const someFilteredSelected = filteredIds.some((id) => selectedIds.has(id));
  const selectedCount = selectedIds.size;

  const toggleSelectAll = () => {
    setSelectedIds((prev) => {
      const next = new Set(prev);
      if (allFilteredSelected) {
        filteredIds.forEach((id) => next.delete(id));
      } else {
        filteredIds.forEach((id) => next.add(id));
      }
      return next;
    });
  };

  const toggleSelectRow = (id) => {
    setSelectedIds((prev) => {
      const next = new Set(prev);
      if (next.has(id)) next.delete(id);
      else next.add(id);
      return next;
    });
  };

  const clearSelection = () => setSelectedIds(new Set());

  const selectedIdArray = useMemo(() => Array.from(selectedIds), [selectedIds]);

  const runBulk = (newStatus, notes = '') => {
    if (selectedIdArray.length === 0) return;
    if (onBulkStatusChange) {
      onBulkStatusChange(selectedIdArray, newStatus, notes);
    } else if (onStatusChange) {
      // Fallback: call onStatusChange for each selected applicant
      selectedIdArray.forEach((id) => onStatusChange(id, newStatus, notes));
    }
    clearSelection();
  };

  const handleBulkShortlist = () => runBulk('shortlisted', 'Bulk shortlisted');
  const handleBulkReject = () => runBulk('rejected', 'Bulk rejected');
  const handleBulkSchedule = () => {
    if (selectedIdArray.length === 0) return;
    const selectedApps = applicants.filter((a) => selectedIds.has(a.application_id));
    if (onScheduleInterview) {
      selectedApps.forEach((app) => onScheduleInterview(app));
    }
    clearSelection();
  };

  // A5: Bulk eligibility override
  const handleBulkOverride = () => {
    if (selectedIdArray.length === 0) return;
    if (onBulkOverrideEligibility) {
      onBulkOverrideEligibility(selectedIdArray);
    }
    clearSelection();
  };

  // ── Expandable rows ──────────────────────────────────────────────────────
  const [expandedIds, setExpandedIds] = useState(() => new Set());

  const toggleExpand = (id) => {
    setExpandedIds((prev) => {
      const next = new Set(prev);
      if (next.has(id)) next.delete(id);
      else next.add(id);
      return next;
    });
  };

  // ── Reject modal ─────────────────────────────────────────────────────────
  const [rejectModal, setRejectModal] = useState(null);
  const [rejectReason, setRejectReason] = useState('');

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

  // ── Override modal ───────────────────────────────────────────────────────
  const [overrideModal, setOverrideModal] = useState(null);
  const [overrideReason, setOverrideReason] = useState('');
  const [overrideEligible, setOverrideEligible] = useState(true);
  const [overrideErrors, setOverrideErrors] = useState({});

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

  // ── Email action ─────────────────────────────────────────────────────────
  const handleEmail = (app) => {
    if (onSendEmail) {
      onSendEmail(app);
      return;
    }
    // Fallback: open mailto with pre-filled subject/body
    const email = app.applicant_email || '';
    const subject = encodeURIComponent(`Regarding your application for ${app.job_title || 'the role'}`);
    const body = encodeURIComponent(
      `Hi ${app.applicant_name || ''},\n\nWe're reaching out regarding your application.\n\nRegards,\nPlacement Team`,
    );
    window.location.href = `mailto:${email}?subject=${subject}&body=${body}`;
  };

  // ── Render helpers ───────────────────────────────────────────────────────
  const statusBadge = (status) => (
    <span className={`px-2 py-1 rounded-full text-xs font-medium capitalize ${STATUS_BADGE[status] || 'bg-gray-100 text-gray-800'}`}>
      {STATUS_LABELS[status] || status}
    </span>
  );

  const renderTimeline = (app) => {
    const history = app.status_history || app.timeline || app.status_changes;
    if (!history || !Array.isArray(history) || history.length === 0) {
      return (
        <div>
          <div className="text-xs text-gray-400 italic">No status history available.</div>
          <div style={{ fontSize: '13px', marginTop: '4px', color: '#6b7280' }}>
            Status updates will appear here once the applicant&apos;s pipeline changes.
          </div>
        </div>
      );
    }
    return (
      <ol className="border-l-2 border-gray-200 ml-2 space-y-3">
        {history.map((entry, idx) => {
          const status = entry.status || entry.placement_status || entry.to;
          const at = entry.changed_at || entry.created_at || entry.at || entry.timestamp;
          const by = entry.changed_by_name || entry.by_name || entry.actor_name;
          const note = entry.notes || entry.note;
          return (
            <li key={idx} className="ml-4">
              <div className="flex items-center gap-2">
                <span className="w-2 h-2 rounded-full bg-indigo-400 -ml-[1.30rem] border-2 border-white" />
                {statusBadge(status)}
                <span className="text-xs text-gray-400">{formatDate(at)}</span>
              </div>
              {by && <div className="text-xs text-gray-500 mt-0.5">by {by}</div>}
              {note && <div className="text-xs text-gray-600 mt-0.5">{note}</div>}
            </li>
          );
        })}
      </ol>
    );
  };

  const renderExpandedRow = (app) => (
    <tr key={`${app.application_id}-detail`} className="bg-gray-50">
      <td colSpan={9} className="px-6 py-4">
        <div className="grid grid-cols-1 md:grid-cols-3 gap-4 text-sm">
          {/* Contact & profile */}
          <div className="space-y-2">
            <div className="font-medium text-gray-700 mb-1">Contact</div>
            <div className="flex items-center gap-2 text-gray-600">
              <EnvelopeIcon className="w-4 h-4 text-gray-400" />
              <span className="break-all">{app.applicant_email || '—'}</span>
            </div>
            <div className="flex items-center gap-2 text-gray-600">
              <PhoneIcon className="w-4 h-4 text-gray-400" />
              <span>{app.applicant_phone || app.phone || '—'}</span>
            </div>
            {app.applicant_resume_url || app.resume_url ? (
              <a
                href={app.applicant_resume_url || app.resume_url}
                target="_blank"
                rel="noopener noreferrer"
                className="flex items-center gap-2 text-indigo-600 hover:text-indigo-900"
                data-testid={`resume-link-${app.application_id}`}
              >
                <DocumentTextIcon className="w-4 h-4" />
                View Resume
              </a>
            ) : (
              <div className="flex items-center gap-2 text-gray-400">
                <DocumentTextIcon className="w-4 h-4" />
                <span>No resume</span>
              </div>
            )}
          </div>

          {/* Academic & application meta */}
          <div className="space-y-2">
            <div className="font-medium text-gray-700 mb-1">Academics & Application</div>
            <div className="text-gray-600">
              <span className="text-gray-500">CGPA:</span> {app.cgpa ?? '—'}
            </div>
            <div className="text-gray-600">
              <span className="text-gray-500">Backlog status:</span> {app.backlog_status || '—'}
            </div>
            <div className="text-gray-600">
              <span className="text-gray-500">Eligible:</span>{' '}
              {app.is_eligible ? 'Yes' : 'No'}
            </div>
            <div className="flex items-center gap-2 text-gray-600">
              <CalendarIcon className="w-4 h-4 text-gray-400" />
              <span className="text-gray-500">Applied:</span> {formatDate(app.applied_at || app.applied_on || app.created_at)}
            </div>
          </div>

          {/* Status timeline */}
          <div className="space-y-2">
            <div className="font-medium text-gray-700 mb-1">Status Timeline</div>
            {renderTimeline(app)}
          </div>
        </div>
      </td>
    </tr>
  );

  // Total columns now: checkbox + chevron + 7 existing = 9
  const COLSPAN = 9;

  return (
    <div className="space-y-4">
      <div className="flex flex-col md:flex-row md:justify-between md:items-center gap-3">
        <input
          type="text"
          placeholder="Search applicants..."
          value={search}
          onChange={handleSearchChange}
          className="rounded-md border-gray-300 shadow-sm focus:border-indigo-500 focus:ring-indigo-500 sm:text-sm"
          data-testid="applicant-search"
        />
        <select
          value={statusFilter}
          onChange={handleStatusFilterChange}
          className="rounded-md border-gray-300 shadow-sm focus:border-indigo-500 focus:ring-indigo-500 sm:text-sm"
          data-testid="applicant-status-filter"
        >
          <option value="all">All statuses</option>
          {PLACEMENT_STATUSES.map((s) => (
            <option key={s} value={s}>{STATUS_LABELS[s]}</option>
          ))}
        </select>
      </div>

      {/* Bulk action bar */}
      {selectedCount > 0 && (
        <div
          className="flex flex-wrap items-center gap-3 bg-indigo-50 border border-indigo-200 rounded-lg px-4 py-3"
          data-testid="bulk-action-bar"
        >
          <span className="text-sm font-medium text-indigo-800">
            {selectedCount} selected
          </span>
          <div className="flex flex-wrap gap-2 ml-auto">
            <button
              onClick={handleBulkShortlist}
              disabled={readOnly}
              className="inline-flex items-center gap-1 px-3 py-1.5 rounded-md text-sm font-medium text-white bg-indigo-600 hover:bg-indigo-700 disabled:opacity-50"
              data-testid="bulk-shortlist"
            >
              Shortlist Selected
            </button>
            <button
              onClick={handleBulkReject}
              disabled={readOnly}
              className="inline-flex items-center gap-1 px-3 py-1.5 rounded-md text-sm font-medium text-white bg-red-600 hover:bg-red-700 disabled:opacity-50"
              data-testid="bulk-reject"
            >
              Reject Selected
            </button>
            <button
              onClick={handleBulkSchedule}
              disabled={readOnly}
              className="inline-flex items-center gap-1 px-3 py-1.5 rounded-md text-sm font-medium text-white bg-purple-600 hover:bg-purple-700 disabled:opacity-50"
              data-testid="bulk-schedule"
            >
              Schedule Interviews
            </button>
            {onBulkOverrideEligibility && (
              <button
                onClick={handleBulkOverride}
                disabled={readOnly}
                className="inline-flex items-center gap-1 px-3 py-1.5 rounded-md text-sm font-medium text-white bg-emerald-600 hover:bg-emerald-700 disabled:opacity-50"
                data-testid="bulk-override-eligibility"
              >
                Bulk Override Eligibility
              </button>
            )}
            <button
              onClick={clearSelection}
              className="inline-flex items-center gap-1 px-3 py-1.5 rounded-md text-sm font-medium text-gray-600 bg-white border border-gray-300 hover:bg-gray-50"
              data-testid="bulk-clear"
            >
              <XMarkIcon className="w-4 h-4" />
              Clear
            </button>
          </div>
        </div>
      )}

      <div className="bg-white rounded-lg shadow overflow-hidden">
        <div className="overflow-x-auto">
          <table className="min-w-full divide-y divide-gray-200">
            <thead className="bg-gray-50">
              <tr>
                <th className="px-4 py-3 text-left text-xs font-medium text-gray-500 uppercase tracking-wider w-10">
                  <input
                    type="checkbox"
                    checked={allFilteredSelected}
                    ref={(el) => {
                      if (el) el.indeterminate = !allFilteredSelected && someFilteredSelected;
                    }}
                    onChange={toggleSelectAll}
                    disabled={readOnly || filtered.length === 0}
                    className="rounded border-gray-300 text-indigo-600 focus:ring-indigo-500"
                    data-testid="select-all-applicants"
                    aria-label="Select all applicants"
                  />
                </th>
                <th className="px-2 py-3 text-left text-xs font-medium text-gray-500 uppercase tracking-wider w-8"></th>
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
                  <td colSpan={COLSPAN} className="px-6 py-8 text-center text-gray-500">
                    No applicants found.
                  </td>
                </tr>
              )}
              {filtered.map((app) => {
                const isExpanded = expandedIds.has(app.application_id);
                const isSelected = selectedIds.has(app.application_id);
                return (
                  <React.Fragment key={app.application_id}>
                    <tr className={isSelected ? 'bg-indigo-50' : undefined}>
                      <td className="px-4 py-4 whitespace-nowrap">
                        <input
                          type="checkbox"
                          checked={isSelected}
                          onChange={() => toggleSelectRow(app.application_id)}
                          disabled={readOnly}
                          className="rounded border-gray-300 text-indigo-600 focus:ring-indigo-500"
                          data-testid={`select-applicant-${app.application_id}`}
                          aria-label={`Select ${app.applicant_name || app.applicant_email}`}
                        />
                      </td>
                      <td className="px-2 py-4 whitespace-nowrap">
                        <button
                          onClick={() => toggleExpand(app.application_id)}
                          className="text-gray-400 hover:text-gray-600 focus:outline-none"
                          data-testid={`expand-toggle-${app.application_id}`}
                          aria-label={isExpanded ? 'Collapse row' : 'Expand row'}
                          aria-expanded={isExpanded}
                        >
                          {isExpanded ? (
                            <ChevronDownIcon className="w-5 h-5" />
                          ) : (
                            <ChevronRightIcon className="w-5 h-5" />
                          )}
                        </button>
                      </td>
                      <td className="px-6 py-4 whitespace-nowrap">
                        <div className="text-sm font-medium text-gray-900">{app.applicant_name || '—'}</div>
                        <div className="text-xs text-gray-500">{app.applicant_email}</div>
                        {(app.applicant_phone || app.phone) && (
                          <div className="text-xs text-gray-400 flex items-center gap-1 mt-0.5">
                            <PhoneIcon className="w-3 h-3" />
                            {app.applicant_phone || app.phone}
                          </div>
                        )}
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
                        {/* Email action — always available when email present */}
                        <button
                          onClick={() => handleEmail(app)}
                          disabled={!app.applicant_email}
                          className="text-teal-600 hover:text-teal-900 disabled:opacity-40 disabled:cursor-not-allowed"
                          data-testid={`action-email-${app.application_id}`}
                          title="Send email"
                        >
                          <EnvelopeIcon className="w-4 h-4 inline" />
                          <span className="ml-1">Email</span>
                        </button>
                      </td>
                    </tr>
                    {isExpanded && renderExpandedRow(app)}
                  </React.Fragment>
                );
              })}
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
