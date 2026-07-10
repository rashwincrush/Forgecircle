/**
 * AdminDriveInterviewsPage — Interview schedule and feedback for a drive
 * FADOS V4 Phase 2
 */

import React, { useEffect, useState, useCallback } from 'react';
import { useParams, Link } from 'react-router-dom';
import {
  fetchPlacementDrive,
  fetchDriveApplicants,
  scheduleInterview,
  recordInterviewFeedback,
} from '../../../api/placementApi';
import { useNotification } from '../../../hooks/useNotification';
import PlacementFeatureGate from '../../Placement/PlacementFeatureGate';
import InterviewScheduleForm from '../../Placement/InterviewScheduleForm';
import InterviewFeedbackForm from '../../Placement/InterviewFeedbackForm';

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

export default function AdminDriveInterviewsPage() {
  const { id } = useParams();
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

  const handleScheduleSave = async (applicationId, scheduledAt, round, notes) => {
    setLoadingId(applicationId, true);
    const { error } = await scheduleInterview(applicationId, scheduledAt, round, notes);
    setLoadingId(applicationId, false);

    if (error) {
      showError(`Failed to schedule interview: ${error.message}`);
    } else {
      showSuccess('Interview scheduled');
      setScheduleModal(null);
      loadAll();
    }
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

  const interviews = applicants.filter((a) =>
    a.placement_status === 'interview_scheduled' ||
    a.placement_status === 'interview_completed' ||
    a.interview_scheduled_at
  );

  if (loading) {
    return (
      <div className="flex justify-center py-12">
        <div className="animate-spin rounded-full h-8 w-8 border-b-2 border-ocean-500"></div>
      </div>
    );
  }

  return (
    <PlacementFeatureGate>
      <div className="container mx-auto p-4 space-y-6">
        <div className="flex justify-between items-center mb-6">
          <div>
            <h1 className="text-2xl font-bold">Interviews</h1>
            {drive && <p className="text-sm text-gray-600">{drive.title}</p>}
          </div>
          <div className="space-x-2">
            <Link to={`/admin/placement-drives/${id}`} className="text-gray-600 hover:text-gray-900">← Back</Link>
          </div>
        </div>

        <div className="bg-white rounded-lg shadow overflow-hidden">
          <div className="overflow-x-auto">
            <table className="min-w-full divide-y divide-gray-200">
              <thead className="bg-gray-50">
                <tr>
                  <th scope="col" className="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase">Student</th>
                  <th scope="col" className="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase">Job</th>
                  <th scope="col" className="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase">Status</th>
                  <th scope="col" className="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase">Scheduled</th>
                  <th scope="col" className="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase">Round</th>
                  <th scope="col" className="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase">Actions</th>
                </tr>
              </thead>
              <tbody className="bg-white divide-y divide-gray-200">
                {interviews.length === 0 && (
                  <tr>
                    <td colSpan={6} className="px-6 py-8 text-center text-gray-500">No interviews scheduled.</td>
                  </tr>
                )}
                {interviews.map((app) => (
                  <tr key={app.application_id}>
                    <td className="px-6 py-4 whitespace-nowrap">
                      <div className="text-sm font-medium text-gray-900">{app.applicant_name || '—'}</div>
                      <div className="text-xs text-gray-500">{app.applicant_email}</div>
                    </td>
                    <td className="px-6 py-4 whitespace-nowrap text-sm text-gray-500">{app.job_title || '—'}</td>
                    <td className="px-6 py-4 whitespace-nowrap text-sm text-gray-500 capitalize">{STATUS_LABELS[app.placement_status] || app.placement_status}</td>
                    <td className="px-6 py-4 whitespace-nowrap text-sm text-gray-500">
                      {app.interview_scheduled_at ? new Date(app.interview_scheduled_at).toLocaleString() : '—'}
                    </td>
                    <td className="px-6 py-4 whitespace-nowrap text-sm text-gray-500">{app.interview_round || '—'}</td>
                    <td className="px-6 py-4 whitespace-nowrap text-sm font-medium space-x-2">
                      <button
                        onClick={() => setScheduleModal(app)}
                        className="text-purple-600 hover:text-purple-900 min-h-[44px]"
                        data-testid={`interview-reschedule-${app.application_id}`}
                      >
                        Reschedule
                      </button>
                      <button
                        onClick={() => setFeedbackModal(app)}
                        className="text-blue-600 hover:text-blue-900 min-h-[44px]"
                        data-testid={`interview-feedback-${app.application_id}`}
                      >
                        Feedback
                      </button>
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        </div>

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
