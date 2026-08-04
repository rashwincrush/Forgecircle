/**
 * AdminDriveApplicantsPage — Manage applicants for a placement drive
 * ForgeRouter V4 Phase 2
 */

import React, { useEffect, useState, useCallback, useRef } from 'react';
import { useParams, Link, useNavigate } from 'react-router-dom';
import {
  fetchPlacementDrive,
  fetchDriveApplicants,
  updateApplicationPipelineStatus,
  scheduleInterview,
  recordInterviewFeedback,
  manualEligibilityOverride,
  bulkEligibilityOverride,
  notifyPlacementStatusChange,
  notifyInterviewScheduled,
} from '../../../api/placementApi';
import { logActivity } from '../../../utils/activityLogger';
import { useNotification } from '../../../hooks/useNotification';
import { useFeatureFlag } from '../../../hooks/useFeatureFlag';
import PlacementFeatureGate from '../../Placement/PlacementFeatureGate';
import ApplicantPipelineTable from '../../Placement/ApplicantPipelineTable';
import InterviewScheduleForm from '../../Placement/InterviewScheduleForm';
import InterviewFeedbackForm from '../../Placement/InterviewFeedbackForm';
import { FeatureUnavailable } from '../../shared';
import { useFocusTrap } from '../../../hooks/useFocusTrap';
import { usePermissions } from '../../../hooks/usePermissions';

export default function AdminDriveApplicantsPage({ embedded = false }) {
  const { id } = useParams();
  const navigate = useNavigate();
  const { showSuccess, showError } = useNotification();
  // VULN-027: Gate applicant tracking with applicant_tracking_enabled
  const applicantTrackingEnabled = useFeatureFlag('applicant_tracking_enabled');
  const [drive, setDrive] = useState(null);
  const [applicants, setApplicants] = useState([]);
  const [loading, setLoading] = useState(true);
  const [loadingIds, setLoadingIds] = useState(new Set());
  const [scheduleModal, setScheduleModal] = useState(null);
  const [feedbackModal, setFeedbackModal] = useState(null);
  // SYS2: Pagination state
  const PAGE_LIMIT = 50;
  const [offset, setOffset] = useState(0);
  const [loadingMore, setLoadingMore] = useState(false);
  const [hasMore, setHasMore] = useState(false);
  // A5: Bulk override modal state
  const [bulkOverrideModal, setBulkOverrideModal] = useState(false);
  const [bulkOverrideReason, setBulkOverrideReason] = useState('');
  const [bulkOverrideLoading, setBulkOverrideLoading] = useState(false);

  const scheduleModalRef = useRef(null);
  const feedbackModalRef = useRef(null);
  const bulkOverrideModalRef = useRef(null);
  useFocusTrap(scheduleModalRef, !!scheduleModal, () => setScheduleModal(null));
  useFocusTrap(feedbackModalRef, !!feedbackModal, () => setFeedbackModal(null));
  useFocusTrap(bulkOverrideModalRef, !!bulkOverrideModal, () => setBulkOverrideModal(false));

  const loadAll = useCallback(async () => {
    setLoading(true);
    setOffset(0);
    const [driveRes, applicantsRes] = await Promise.all([
      fetchPlacementDrive(id),
      fetchDriveApplicants(id, PAGE_LIMIT, 0),
    ]);

    if (driveRes.error) {
      showError('Failed to load drive');
    } else {
      setDrive(driveRes.data);
    }

    if (applicantsRes.error) {
      showError(`Failed to load applicants: ${applicantsRes.error.message}`);
    } else {
      const list = applicantsRes.data || [];
      setApplicants(list);
      setHasMore(list.length === PAGE_LIMIT);
    }
    setLoading(false);
  }, [id, showError]);

  // SYS2: Load more applicants (append to existing list)
  const loadMore = useCallback(async () => {
    const nextOffset = offset + PAGE_LIMIT;
    setLoadingMore(true);
    const { data, error } = await fetchDriveApplicants(id, PAGE_LIMIT, nextOffset);
    if (error) {
      showError(`Failed to load more applicants: ${error.message}`);
    } else {
      const list = data || [];
      setApplicants((prev) => [...prev, ...list]);
      setOffset(nextOffset);
      setHasMore(list.length === PAGE_LIMIT);
    }
    setLoadingMore(false);
  }, [id, offset, showError]);

  useEffect(() => {
    loadAll();
  }, [loadAll]);

  const setLoadingId = (applicationId, isLoading) => {
    setLoadingIds((prev) => {
      const next = new Set(prev);
      if (isLoading) next.add(applicationId);
      else next.delete(applicationId);
      return next;
    });
  };

  const handleStatusChange = async (applicationId, newStatus, notes = null) => {
    setLoadingId(applicationId, true);
    const { error } = await updateApplicationPipelineStatus(applicationId, newStatus, notes);
    setLoadingId(applicationId, false);

    if (error) {
      showError(`Failed to update status: ${error.message}`);
    } else {
      showSuccess('Status updated');
      if (applicants.find(a => a.application_id === applicationId)) {
        const app = applicants.find(a => a.application_id === applicationId);
        const applicantId = app?.applicant_id;
        if (applicantId) {
          await notifyPlacementStatusChange(applicationId, applicantId, newStatus, drive?.title || 'placement drive');
        }
      }
      await logActivity({ action: 'placement_status_change', meta: { application_id: applicationId, new_status: newStatus } });
      loadAll();
    }
  };

  const handleSchedule = (app) => {
    setScheduleModal(app);
    setFeedbackModal(null);
  };

  const handleScheduleSave = async (applicationId, scheduledAt, round, notes) => {
    setLoadingId(applicationId, true);
    const { error } = await scheduleInterview(applicationId, scheduledAt, round, notes);
    setLoadingId(applicationId, false);

    if (error) {
      showError(`Failed to schedule interview: ${error.message}`);
    } else {
      showSuccess('Interview scheduled');
      // PLM-02: Notify student about interview scheduling
      const app = applicants.find(a => a.application_id === applicationId);
      const applicantId = app?.applicant_id;
      if (applicantId) {
        await notifyInterviewScheduled(applicantId, drive?.title || 'placement drive', scheduledAt, round);
      }
      await logActivity({ action: 'interview_scheduled', meta: { application_id: applicationId, scheduled_at: scheduledAt, round } });
      setScheduleModal(null);
      loadAll();
    }
  };

  const handleFeedback = (app) => {
    setFeedbackModal(app);
    setScheduleModal(null);
  };

  const handleFeedbackSave = async (applicationId, feedback, outcome, round) => {
    setLoadingId(applicationId, true);
    const { error } = await recordInterviewFeedback(applicationId, feedback, outcome, round);
    setLoadingId(applicationId, false);

    if (error) {
      showError(`Failed to record feedback: ${error.message}`);
    } else {
      showSuccess('Feedback recorded');
      setFeedbackModal(null);
      loadAll();
    }
  };

  const handleOverride = async (applicationId, eligible, reason) => {
    setLoadingId(applicationId, true);
    const { error } = await manualEligibilityOverride(applicationId, eligible, reason);
    setLoadingId(applicationId, false);

    if (error) {
      showError(`Failed to override: ${error.message}`);
    } else {
      showSuccess('Eligibility override saved');
      loadAll();
    }
  };

  // A5: Bulk eligibility override
  const handleBulkOverrideClick = (selectedIds) => {
    setBulkOverrideReason('');
    setBulkOverrideModal(selectedIds);
  };

  const handleBulkOverrideConfirm = async () => {
    const reason = bulkOverrideReason.trim();
    if (!reason) {
      showError('A reason is required for eligibility override');
      return;
    }
    const selectedIds = Array.isArray(bulkOverrideModal) ? bulkOverrideModal : [];
    setBulkOverrideLoading(true);
    const { data: results, error } = await bulkEligibilityOverride(selectedIds, true, reason);
    setBulkOverrideLoading(false);

    if (error) {
      showError(`Bulk override failed: ${error.message}`);
      return;
    }
    const failed = (results || []).filter((r) => r.error);
    if (failed.length > 0) {
      showError(`Override completed with ${failed.length} failure(s) out of ${selectedIds.length}`);
    } else {
      showSuccess(`Eligibility override applied to ${selectedIds.length} applicant(s)`);
    }
    setBulkOverrideModal(false);
    setBulkOverrideReason('');
    loadAll();
  };

  // RCA-A3 fix: Defense-in-depth — verify placement staff role at component level.
  // Placement officers are NOT admins — check isPlacementStaff, not isAdminLike.
  const { isPlacementStaff } = usePermissions();
  if (!isPlacementStaff) {
    return <div className="p-6 text-center text-gray-500">You do not have permission to access this page.</div>;
  }

  if (loading) {
    return (
      <div className="flex justify-center py-12">
        <div className="animate-spin rounded-full h-8 w-8 border-b-2 border-ocean-500"></div>
      </div>
    );
  }

  return (
    <PlacementFeatureGate>
      {/* VULN-027: Applicant tracking sub-feature gate */}
      {!applicantTrackingEnabled ? (
        <FeatureUnavailable
          title="Applicant Tracking Unavailable"
          message="The Applicant Tracking feature is not enabled for your tenant."
        />
      ) : (
      <div className={embedded ? 'space-y-6' : 'container mx-auto p-4 space-y-6'}>
        {!embedded && (
          <div className="flex justify-between items-center mb-6">
            <div>
              <h1 className="text-2xl font-bold">Applicants</h1>
              {drive && <p className="text-sm text-gray-600">{drive.title}</p>}
            </div>
            <div className="space-x-2">
              <Link to={`/placement-staff/drives/${id}`} className="text-gray-600 hover:text-gray-900">← Back</Link>
            </div>
          </div>
        )}

        <ApplicantPipelineTable
          applicants={applicants}
          jobs={[]}
          onStatusChange={handleStatusChange}
          onScheduleInterview={handleSchedule}
          onRecordFeedback={handleFeedback}
          onOverrideEligibility={handleOverride}
          onBulkOverrideEligibility={handleBulkOverrideClick}
          onMakeOffer={() => navigate(`/placement-staff/drives/${id}/offers`)}
          loadingIds={loadingIds}
          readOnly={false}
        />

        {/* SYS2: Pagination — count + Load More */}
        <div className="flex flex-col sm:flex-row sm:items-center sm:justify-between gap-3 pt-2">
          <span className="text-sm text-gray-600" data-testid="applicant-count">
            Showing {applicants.length} applicant{applicants.length === 1 ? '' : 's'}
            {hasMore ? ' of …' : ''}
          </span>
          {hasMore && (
            <button
              onClick={loadMore}
              disabled={loadingMore}
              className="inline-flex items-center justify-center px-4 py-2 rounded-md text-sm font-medium text-white bg-ocean-600 hover:bg-ocean-700 disabled:opacity-50"
              data-testid="load-more-applicants"
            >
              {loadingMore ? 'Loading…' : 'Load More'}
            </button>
          )}
        </div>

        {scheduleModal && (
          <div ref={scheduleModalRef} className="fixed inset-0 bg-black bg-opacity-50 flex items-center justify-center z-50" role="dialog" aria-modal="true" aria-label="Schedule Interview">
            <div className="w-full max-w-lg">
              <InterviewScheduleForm
                application={scheduleModal}
                onSave={handleScheduleSave}
                onCancel={() => setScheduleModal(null)}
                loading={loadingIds.has(scheduleModal.application_id)}
              />
            </div>
          </div>
        )}

        {feedbackModal && (
          <div ref={feedbackModalRef} className="fixed inset-0 bg-black bg-opacity-50 flex items-center justify-center z-50" role="dialog" aria-modal="true" aria-label="Record Interview Feedback">
            <div className="w-full max-w-lg">
              <InterviewFeedbackForm
                application={feedbackModal}
                onSave={handleFeedbackSave}
                onCancel={() => setFeedbackModal(null)}
                loading={loadingIds.has(feedbackModal.application_id)}
              />
            </div>
          </div>
        )}

        {/* A5: Bulk eligibility override modal */}
        {bulkOverrideModal && (
          <div ref={bulkOverrideModalRef} className="fixed inset-0 bg-black bg-opacity-50 flex items-center justify-center z-50" role="dialog" aria-modal="true" aria-label="Bulk Override Eligibility">
            <div className="w-full max-w-md bg-white rounded-lg shadow-xl p-6 space-y-4">
              <div>
                <h3 className="text-lg font-semibold text-gray-900">Bulk Override Eligibility</h3>
                <p className="text-sm text-gray-600 mt-1">
                  Mark {Array.isArray(bulkOverrideModal) ? bulkOverrideModal.length : 0} selected applicant(s) as eligible.
                </p>
              </div>
              <div>
                <label className="block text-sm font-medium text-gray-700 mb-1">Reason</label>
                <textarea
                  value={bulkOverrideReason}
                  onChange={(e) => setBulkOverrideReason(e.target.value)}
                  rows={3}
                  placeholder="Provide a reason for the bulk eligibility override…"
                  className="w-full rounded-md border-gray-300 shadow-sm focus:border-indigo-500 focus:ring-indigo-500 sm:text-sm"
                  data-testid="bulk-override-reason"
                />
              </div>
              <div className="flex justify-end gap-2 pt-2">
                <button
                  onClick={() => { setBulkOverrideModal(false); setBulkOverrideReason(''); }}
                  disabled={bulkOverrideLoading}
                  className="px-4 py-2 rounded-md text-sm font-medium text-gray-600 bg-white border border-gray-300 hover:bg-gray-50 disabled:opacity-50"
                >
                  Cancel
                </button>
                <button
                  onClick={handleBulkOverrideConfirm}
                  disabled={bulkOverrideLoading || !bulkOverrideReason.trim()}
                  className="px-4 py-2 rounded-md text-sm font-medium text-white bg-emerald-600 hover:bg-emerald-700 disabled:opacity-50"
                  data-testid="bulk-override-confirm"
                >
                  {bulkOverrideLoading ? 'Applying…' : 'Apply Override'}
                </button>
              </div>
            </div>
          </div>
        )}
      </div>
      )}
    </PlacementFeatureGate>
  );
}
