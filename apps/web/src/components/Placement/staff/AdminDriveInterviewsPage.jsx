/**
 * AdminDriveInterviewsPage — Interview schedule and feedback for a drive
 * ForgeRouter V4 Phase 2
 *
 * Features:
 * - List / Calendar view toggle with week grid
 * - Feedback aggregation modal (all rounds in one timeline)
 * - Cross-drive interview view link
 */

import React, { useEffect, useState, useCallback, useMemo, useRef } from 'react';
import { useParams, Link } from 'react-router-dom';
import {
  CalendarDaysIcon,
  ListBulletIcon,
  ChevronLeftIcon,
  ChevronRightIcon,
  XMarkIcon,
} from '@heroicons/react/24/outline';
import {
  fetchPlacementDrive,
  fetchDriveApplicants,
  scheduleInterview,
  recordInterviewFeedback,
  notifyInterviewScheduled,
  notifyPlacementStatusChange,
} from '../../../api/placementApi';
import { logActivity } from '../../../utils/activityLogger';
import { useNotification } from '../../../hooks/useNotification';
import PlacementFeatureGate from '../../Placement/PlacementFeatureGate';
import InterviewScheduleForm from '../../Placement/InterviewScheduleForm';
import InterviewFeedbackForm from '../../Placement/InterviewFeedbackForm';
import { parseNotes } from '../../Placement/InterviewScheduleForm';
import { useFocusTrap } from '../../../hooks/useFocusTrap';
import { usePermissions } from '../../../hooks/usePermissions';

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

const OUTCOME_LABELS = {
  next_round: 'Move to next round',
  offer: 'Move to offer',
  reject: 'Reject',
  no_show: 'No-show / Reject',
};

const WEEKDAYS = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];

function startOfWeek(date) {
  const d = new Date(date);
  d.setHours(0, 0, 0, 0);
  d.setDate(d.getDate() - d.getDay());
  return d;
}

function addDays(date, days) {
  const d = new Date(date);
  d.setDate(d.getDate() + days);
  return d;
}

function isSameDay(a, b) {
  return a.getFullYear() === b.getFullYear() &&
    a.getMonth() === b.getMonth() &&
    a.getDate() === b.getDate();
}

function formatDateKey(date) {
  const y = date.getFullYear();
  const m = String(date.getMonth() + 1).padStart(2, '0');
  const d = String(date.getDate()).padStart(2, '0');
  return `${y}-${m}-${d}`;
}

/**
 * Build a timeline of feedback rounds from an applicant object.
 * The applicant may have interview_feedback, interview_outcome, interview_round,
 * and interview_scheduled_at fields. If multiple rounds exist, they may be
 * encoded as arrays or as separate fields. This handles both single-round
 * (scalar) and multi-round (array) shapes defensively.
 */
function buildFeedbackTimeline(applicant) {
  if (!applicant) return [];

  const wrap = (value) => {
    if (value === null || value === undefined) return [];
    return Array.isArray(value) ? value : [value];
  };

  const feedbacks = wrap(applicant.interview_feedback);
  const outcomes = wrap(applicant.interview_outcome);
  const rounds = wrap(applicant.interview_round);
  const dates = wrap(applicant.interview_scheduled_at);

  const maxLen = Math.max(feedbacks.length, outcomes.length, rounds.length, dates.length);
  if (maxLen === 0) return [];

  const timeline = [];
  for (let i = 0; i < maxLen; i += 1) {
    const feedback = feedbacks[i] ?? null;
    const outcome = outcomes[i] ?? null;
    const round = rounds[i] ?? null;
    const date = dates[i] ?? null;
    if (feedback || outcome || round) {
      timeline.push({ feedback, outcome, round, date, index: i });
    }
  }
  return timeline;
}

export default function AdminDriveInterviewsPage({ embedded = false }) {
  const { id } = useParams();
  const { showSuccess, showError } = useNotification();
  const [drive, setDrive] = useState(null);
  const [applicants, setApplicants] = useState([]);
  const [loading, setLoading] = useState(true);
  const [loadingIds, setLoadingIds] = useState(new Set());
  const [scheduleModal, setScheduleModal] = useState(null);
  const [feedbackModal, setFeedbackModal] = useState(null);
  const [feedbackViewModal, setFeedbackViewModal] = useState(null);
  const [viewMode, setViewMode] = useState('list');
  const [weekStart, setWeekStart] = useState(() => startOfWeek(new Date()));

  const scheduleModalRef = useRef(null);
  const feedbackModalRef = useRef(null);
  const feedbackViewModalRef = useRef(null);
  useFocusTrap(scheduleModalRef, !!scheduleModal, () => setScheduleModal(null));
  useFocusTrap(feedbackModalRef, !!feedbackModal, () => setFeedbackModal(null));
  useFocusTrap(feedbackViewModalRef, !!feedbackViewModal, () => setFeedbackViewModal(null));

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

  const handleFeedbackSave = async (applicationId, feedback, outcome, round) => {
    setLoadingId(applicationId, true);
    const { error } = await recordInterviewFeedback(applicationId, feedback, outcome, round);
    setLoadingId(applicationId, false);

    if (error) {
      showError(`Failed to record feedback: ${error.message}`);
    } else {
      showSuccess('Feedback recorded');
      // PLM-02: Notify student about interview feedback/outcome
      const app = applicants.find(a => a.application_id === applicationId);
      const applicantId = app?.applicant_id;
      if (applicantId) {
        const statusForNotif = outcome === 'selected' ? 'shortlisted' : outcome === 'rejected' ? 'rejected' : 'interview_completed';
        await notifyPlacementStatusChange(applicationId, applicantId, statusForNotif, drive?.title || 'placement drive');
      }
      setFeedbackModal(null);
      loadAll();
    }
  };

  const interviews = applicants.filter((a) =>
    a.placement_status === 'interview_scheduled' ||
    a.placement_status === 'interview_completed' ||
    a.interview_scheduled_at
  );

  // Build existing interviews list for conflict detection (exclude the one being edited)
  const existingInterviews = useMemo(
    () => interviews.map((a) => ({
      scheduled_at: a.interview_scheduled_at,
      applicant_name: a.applicant_name || a.applicant_email,
      application_id: a.application_id,
    })).filter((iv) => iv.scheduled_at),
    [interviews]
  );

  // Calendar view: group interviews by day for the current week
  const weekDays = useMemo(() => {
    const days = [];
    for (let i = 0; i < 7; i += 1) {
      days.push(addDays(weekStart, i));
    }
    return days;
  }, [weekStart]);

  const interviewsByDay = useMemo(() => {
    const map = {};
    weekDays.forEach((d) => { map[formatDateKey(d)] = []; });
    interviews.forEach((app) => {
      if (!app.interview_scheduled_at) return;
      const d = new Date(app.interview_scheduled_at);
      const key = formatDateKey(d);
      if (map[key]) {
        map[key].push(app);
      }
    });
    // Sort each day's interviews by time
    Object.keys(map).forEach((key) => {
      map[key].sort((a, b) => new Date(a.interview_scheduled_at) - new Date(b.interview_scheduled_at));
    });
    return map;
  }, [interviews, weekDays]);

  const weekLabel = useMemo(() => {
    const end = addDays(weekStart, 6);
    const startStr = weekStart.toLocaleDateString('en-US', { month: 'short', day: 'numeric' });
    const endStr = end.toLocaleDateString('en-US', { month: 'short', day: 'numeric', year: 'numeric' });
    return `${startStr} – ${endStr}`;
  }, [weekStart]);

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
      <div className={embedded ? 'space-y-6' : 'container mx-auto p-4 space-y-6'}>
        {!embedded && (
          <div className="flex justify-between items-center mb-6">
            <div>
              <h1 className="text-2xl font-bold">Interviews</h1>
              {drive && <p className="text-sm text-gray-600">{drive.title}</p>}
            </div>
            <div className="flex items-center space-x-4">
              <Link to={`/placement-staff/drives/${id}`} className="text-gray-600 hover:text-gray-900">← Back</Link>
            </div>
          </div>
        )}

        {/* View toggle */}
        <div className="flex items-center justify-between">
          <div className="inline-flex rounded-md shadow-sm" role="group">
            <button
              type="button"
              onClick={() => setViewMode('list')}
              className={`inline-flex items-center px-3 py-2 text-sm font-medium rounded-l-md border ${
                viewMode === 'list'
                  ? 'bg-ocean-600 text-white border-ocean-600'
                  : 'bg-white text-gray-700 border-gray-300 hover:bg-gray-50'
              }`}
              data-testid="interview-view-list"
            >
              <ListBulletIcon className="h-4 w-4 mr-1.5" />
              List View
            </button>
            <button
              type="button"
              onClick={() => setViewMode('calendar')}
              className={`inline-flex items-center px-3 py-2 text-sm font-medium rounded-r-md border-t border-r border-b ${
                viewMode === 'calendar'
                  ? 'bg-ocean-600 text-white border-ocean-600'
                  : 'bg-white text-gray-700 border-gray-300 hover:bg-gray-50'
              }`}
              data-testid="interview-view-calendar"
            >
              <CalendarDaysIcon className="h-4 w-4 mr-1.5" />
              Calendar View
            </button>
          </div>

          {viewMode === 'calendar' && (
            <div className="flex items-center space-x-2">
              <button
                type="button"
                onClick={() => setWeekStart((prev) => addDays(prev, -7))}
                className="inline-flex items-center p-1.5 border border-gray-300 rounded-md text-gray-700 bg-white hover:bg-gray-50"
                data-testid="calendar-prev-week"
                aria-label="Previous week"
              >
                <ChevronLeftIcon className="h-5 w-5" />
              </button>
              <span className="text-sm font-medium text-gray-700 min-w-[140px] text-center" data-testid="calendar-week-label">
                {weekLabel}
              </span>
              <button
                type="button"
                onClick={() => setWeekStart((prev) => addDays(prev, 7))}
                className="inline-flex items-center p-1.5 border border-gray-300 rounded-md text-gray-700 bg-white hover:bg-gray-50"
                data-testid="calendar-next-week"
                aria-label="Next week"
              >
                <ChevronRightIcon className="h-5 w-5" />
              </button>
              <button
                type="button"
                onClick={() => setWeekStart(startOfWeek(new Date()))}
                className="ml-1 px-2 py-1.5 text-xs font-medium text-gray-600 border border-gray-300 rounded-md bg-white hover:bg-gray-50"
                data-testid="calendar-today"
              >
                Today
              </button>
            </div>
          )}
        </div>

        {/* List View */}
        {viewMode === 'list' && (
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
                      <td colSpan={6} className="px-6 py-8 text-center text-gray-500">
                        No interviews scheduled.
                        <div style={{ fontSize: '13px', marginTop: '4px', color: '#6b7280' }}>
                          Select an applicant and use &quot;Schedule Interview&quot; to add a round.
                        </div>
                      </td>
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
                        <button
                          onClick={() => setFeedbackViewModal(app)}
                          className="text-green-600 hover:text-green-900 min-h-[44px]"
                          data-testid={`interview-view-feedback-${app.application_id}`}
                        >
                          View Feedback
                        </button>
                      </td>
                    </tr>
                  ))}
                </tbody>
              </table>
            </div>
          </div>
        )}

        {/* Calendar View */}
        {viewMode === 'calendar' && (
          <div className="bg-white rounded-lg shadow p-4">
            <div className="grid grid-cols-7 gap-2" data-testid="calendar-week-grid">
              {weekDays.map((day) => {
                const key = formatDateKey(day);
                const dayInterviews = interviewsByDay[key] || [];
                const isToday = isSameDay(day, new Date());
                return (
                  <div
                    key={key}
                    className={`min-h-[200px] border rounded-md p-2 ${isToday ? 'border-ocean-400 bg-ocean-50' : 'border-gray-200'}`}
                    data-testid={`calendar-day-${key}`}
                  >
                    <div className={`text-xs font-semibold mb-2 ${isToday ? 'text-ocean-700' : 'text-gray-600'}`}>
                      {WEEKDAYS[day.getDay()]} {day.getDate()}
                    </div>
                    <div className="space-y-2">
                      {dayInterviews.length === 0 && (
                        <p className="text-xs text-gray-400">No interviews</p>
                      )}
                      {dayInterviews.map((app) => {
                        const parsed = parseNotes(app.interview_notes);
                        return (
                          <div
                            key={app.application_id}
                            className="rounded-md border border-gray-200 bg-white p-2 text-xs shadow-sm"
                            data-testid={`calendar-card-${app.application_id}`}
                          >
                            <div className="font-medium text-gray-900">
                              {new Date(app.interview_scheduled_at).toLocaleTimeString([], { hour: '2-digit', minute: '2-digit' })}
                            </div>
                            <div className="text-gray-700 truncate">{app.applicant_name || app.applicant_email}</div>
                            <div className="text-gray-500">Round {app.interview_round || '—'}</div>
                            {parsed.meeting_link && (
                              <a
                                href={parsed.meeting_link}
                                target="_blank"
                                rel="noopener noreferrer"
                                className="text-ocean-600 hover:text-ocean-800 underline block mt-1 truncate"
                                data-testid={`calendar-card-link-${app.application_id}`}
                              >
                                Join meeting
                              </a>
                            )}
                          </div>
                        );
                      })}
                    </div>
                  </div>
                );
              })}
            </div>
          </div>
        )}

        {scheduleModal && (
          <div ref={scheduleModalRef} className="fixed inset-0 bg-black bg-opacity-50 flex items-center justify-center z-50" role="dialog" aria-modal="true" aria-label="Schedule Interview">
            <div className="w-full max-w-lg max-h-[90vh] overflow-y-auto">
              <InterviewScheduleForm
                application={scheduleModal}
                onSave={handleScheduleSave}
                onCancel={() => setScheduleModal(null)}
                loading={loadingIds.has(scheduleModal.application_id)}
                existingInterviews={existingInterviews}
                initialValues={scheduleModal.interview_scheduled_at ? {
                  scheduled_at: scheduleModal.interview_scheduled_at,
                  round: scheduleModal.interview_round,
                  notes: scheduleModal.interview_notes,
                } : null}
              />
            </div>
          </div>
        )}

        {feedbackModal && (
          <div ref={feedbackModalRef} className="fixed inset-0 bg-black bg-opacity-50 flex items-center justify-center z-50" role="dialog" aria-modal="true" aria-label="Record Interview Feedback">
            <div className="w-full max-w-lg max-h-[90vh] overflow-y-auto">
              <InterviewFeedbackForm
                application={feedbackModal}
                onSave={handleFeedbackSave}
                onCancel={() => setFeedbackModal(null)}
                loading={loadingIds.has(feedbackModal.application_id)}
              />
            </div>
          </div>
        )}

        {feedbackViewModal && (
          <div
            ref={feedbackViewModalRef}
            className="fixed inset-0 bg-black bg-opacity-50 flex items-center justify-center z-50"
            role="dialog"
            aria-modal="true"
            aria-label="View Interview Feedback"
            data-testid="feedback-view-modal"
          >
            <div className="w-full max-w-lg max-h-[90vh] overflow-y-auto bg-white rounded-lg shadow-lg">
              <div className="flex items-center justify-between p-4 border-b border-gray-200">
                <div>
                  <h3 className="text-lg font-semibold text-gray-900">Interview Feedback</h3>
                  <p className="text-sm text-gray-600">
                    {feedbackViewModal.applicant_name || feedbackViewModal.applicant_email}
                  </p>
                </div>
                <button
                  type="button"
                  onClick={() => setFeedbackViewModal(null)}
                  className="text-gray-400 hover:text-gray-500"
                  data-testid="feedback-view-close"
                  aria-label="Close"
                >
                  <XMarkIcon className="h-6 w-6" />
                </button>
              </div>
              <div className="p-4">
                <FeedbackTimeline applicant={feedbackViewModal} />
              </div>
            </div>
          </div>
        )}
      </div>
    </PlacementFeatureGate>
  );
}

/**
 * FeedbackTimeline — renders all feedback rounds for an applicant in a timeline.
 */
function FeedbackTimeline({ applicant }) {
  const timeline = buildFeedbackTimeline(applicant);

  if (timeline.length === 0) {
    return (
      <div className="text-center py-6" data-testid="feedback-timeline-empty">
        <p className="text-sm text-gray-500">No feedback recorded yet.</p>
        <div style={{ fontSize: '13px', marginTop: '4px', color: '#6b7280' }}>
          Use the &quot;Feedback&quot; button on an applicant to record interview feedback.
        </div>
      </div>
    );
  }

  return (
    <ol className="relative border-l border-gray-200 ml-3 space-y-6" data-testid="feedback-timeline">
      {timeline.map((entry, idx) => (
        <li key={idx} className="ml-6">
          <span className="absolute -left-2.5 flex items-center justify-center w-5 h-5 bg-ocean-100 rounded-full ring-4 ring-white">
            <span className="w-2 h-2 bg-ocean-600 rounded-full" />
          </span>
          <div className="bg-gray-50 rounded-lg p-3" data-testid={`feedback-timeline-item-${idx}`}>
            <div className="flex items-center justify-between mb-2">
              <span className="text-sm font-semibold text-gray-900">
                Round {entry.round ?? (idx + 1)}
              </span>
              {entry.date && (
                <span className="text-xs text-gray-500">
                  {new Date(entry.date).toLocaleDateString()}
                </span>
              )}
            </div>
            {entry.outcome && (
              <div className="mb-2">
                <span
                  className={`inline-flex items-center px-2 py-0.5 rounded text-xs font-medium ${
                    entry.outcome === 'offer'
                      ? 'bg-green-100 text-green-800'
                      : entry.outcome === 'reject' || entry.outcome === 'no_show'
                      ? 'bg-red-100 text-red-800'
                      : 'bg-blue-100 text-blue-800'
                  }`}
                >
                  {OUTCOME_LABELS[entry.outcome] || entry.outcome}
                </span>
              </div>
            )}
            {entry.feedback ? (
              <p className="text-sm text-gray-700 whitespace-pre-wrap">{entry.feedback}</p>
            ) : (
              <div>
                <p className="text-sm text-gray-400 italic">No feedback text recorded.</p>
                <div style={{ fontSize: '13px', marginTop: '4px', color: '#6b7280' }}>
                  Edit this round to add written feedback notes.
                </div>
              </div>
            )}
          </div>
        </li>
      ))}
    </ol>
  );
}
