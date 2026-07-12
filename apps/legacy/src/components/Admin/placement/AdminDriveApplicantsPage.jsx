/**
 * AdminDriveApplicantsPage — Manage applicants for a placement drive
 * FADOS V4 Phase 2
 */

import React, { useEffect, useState, useCallback } from 'react';
import { useParams, Link, useNavigate } from 'react-router-dom';
import {
  fetchPlacementDrive,
  fetchDriveApplicants,
  updateApplicationPipelineStatus,
  scheduleInterview,
  recordInterviewFeedback,
  manualEligibilityOverride,
  notifyPlacementStatusChange,
  notifyInterviewScheduled,
} from '../../../api/placementApi';
import { logActivity } from '../../../utils/activityLogger';
import { useNotification } from '../../../hooks/useNotification';
import PlacementFeatureGate from '../../Placement/PlacementFeatureGate';
import ApplicantPipelineTable from '../../Placement/ApplicantPipelineTable';
import InterviewScheduleForm from '../../Placement/InterviewScheduleForm';
import InterviewFeedbackForm from '../../Placement/InterviewFeedbackForm';

export default function AdminDriveApplicantsPage({ embedded = false }) {
  const { id } = useParams();
  const navigate = useNavigate();
  const { showSuccess, showError } = useNotification();
  const [drive, setDrive] = useState(null);
  const [applicants, setApplicants] = useState([]);
  const [loading, setLoading] = useState(true);
  const [loadingIds, setLoadingIds] = useState(new Set());
  const [scheduleModal, setScheduleModal] = useState(null);
  const [feedbackModal, setFeedbackModal] = useState(null);

  const loadAll = useCallback(async () => {
    setLoading(true);
    const [driveRes, applicantsRes] = await Promise.all([
      fetchPlacementDrive(id),
      fetchDriveApplicants(id),
    ]);

    if (driveRes.error) {
      showError('Failed to load drive');
    } else {
      setDrive(driveRes.data);
    }

    if (applicantsRes.error) {
      showError(`Failed to load applicants: ${applicantsRes.error.message}`);
    } else {
      setApplicants(applicantsRes.data || []);
    }
    setLoading(false);
  }, [id, showError]);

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

  if (loading) {
    return (
      <div className="flex justify-center py-12">
        <div className="animate-spin rounded-full h-8 w-8 border-b-2 border-ocean-500"></div>
      </div>
    );
  }

  return (
    <PlacementFeatureGate>
      <div className={embedded ? 'space-y-6' : 'container mx-auto p-4 space-y-6'}>
        {!embedded && (
          <div className="flex justify-between items-center mb-6">
            <div>
              <h1 className="text-2xl font-bold">Applicants</h1>
              {drive && <p className="text-sm text-gray-600">{drive.title}</p>}
            </div>
            <div className="space-x-2">
              <Link to={`/admin/placement-drives/${id}`} className="text-gray-600 hover:text-gray-900">← Back</Link>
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
          onMakeOffer={() => navigate(`/admin/placement-drives/${id}/offers`)}
          loadingIds={loadingIds}
          readOnly={false}
        />

        {scheduleModal && (
          <div className="fixed inset-0 bg-black bg-opacity-50 flex items-center justify-center z-50" role="dialog" aria-modal="true">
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
          <div className="fixed inset-0 bg-black bg-opacity-50 flex items-center justify-center z-50" role="dialog" aria-modal="true">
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
      </div>
    </PlacementFeatureGate>
  );
}
