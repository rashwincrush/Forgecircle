/**
 * InterviewScheduleForm — Schedule or reschedule an interview
 * ForgeRouter V4 Phase 2
 *
 * Features:
 * - Interview conflict detection (existingInterviews prop)
 * - Interview panel management (stored as [Panel: ...] prefix in notes)
 * - Virtual meeting link (stored as [Link: ...] prefix in notes)
 */

import React, { useState, useMemo } from 'react';
import { validateInterviewSchedule } from '../../utils/placementValidation';

const INITIAL = {
  scheduled_at: '',
  round: 1,
  notes: '',
  panel: '',
  meeting_link: '',
};

/**
 * Parse structured prefixes from a notes string.
 * Supports [Panel: ...] and [Link: ...] prefixes.
 * Returns { panel, meeting_link, notes } with the remaining plain notes.
 */
export function parseNotes(rawNotes) {
  if (!rawNotes || typeof rawNotes !== 'string') {
    return { panel: '', meeting_link: '', notes: '' };
  }
  let panel = '';
  let meetingLink = '';
  let remaining = rawNotes;

  const panelMatch = remaining.match(/\[Panel:\s*([^\]]*)\]/i);
  if (panelMatch) {
    panel = panelMatch[1].trim();
    remaining = remaining.replace(panelMatch[0], '').trim();
  }

  const linkMatch = remaining.match(/\[Link:\s*([^\]]*)\]/i);
  if (linkMatch) {
    meetingLink = linkMatch[1].trim();
    remaining = remaining.replace(linkMatch[0], '').trim();
  }

  return { panel, meeting_link: meetingLink, notes: remaining };
}

/**
 * Build a notes string with structured prefixes for panel and meeting link.
 */
export function buildNotes(panel, meetingLink, notes) {
  const parts = [];
  if (panel && panel.trim()) {
    parts.push(`[Panel: ${panel.trim()}]`);
  }
  if (meetingLink && meetingLink.trim()) {
    parts.push(`[Link: ${meetingLink.trim()}]`);
  }
  if (notes && notes.trim()) {
    parts.push(notes.trim());
  }
  return parts.join(' ');
}

/**
 * Find a conflicting interview within 30 minutes of the given time.
 * Returns the conflicting interview object or null.
 */
export function findConflict(existingInterviews, scheduledAt, excludeApplicationId) {
  if (!existingInterviews || !Array.isArray(existingInterviews) || !scheduledAt) {
    return null;
  }
  const target = new Date(scheduledAt).getTime();
  if (Number.isNaN(target)) return null;

  const THIRTY_MIN = 30 * 60 * 1000;

  return existingInterviews.find((iv) => {
    if (!iv.scheduled_at) return false;
    if (excludeApplicationId && iv.application_id === excludeApplicationId) return false;
    const ivTime = new Date(iv.scheduled_at).getTime();
    if (Number.isNaN(ivTime)) return false;
    return Math.abs(target - ivTime) < THIRTY_MIN;
  }) || null;
}

export default function InterviewScheduleForm({
  application,
  onSave,
  onCancel,
  loading,
  existingInterviews,
  initialValues,
}) {
  const parsedInitial = useMemo(() => {
    if (initialValues && initialValues.notes) {
      const parsed = parseNotes(initialValues.notes);
      return {
        scheduled_at: initialValues.scheduled_at || '',
        round: initialValues.round || 1,
        notes: parsed.notes,
        panel: parsed.panel,
        meeting_link: parsed.meeting_link,
      };
    }
    if (initialValues) {
      return {
        scheduled_at: initialValues.scheduled_at || '',
        round: initialValues.round || 1,
        notes: '',
        panel: '',
        meeting_link: '',
      };
    }
    return INITIAL;
  }, [initialValues]);

  const [form, setForm] = useState(parsedInitial);
  const [errors, setErrors] = useState({});

  const handleChange = (e) => {
    const { name, value } = e.target;
    setForm((prev) => ({ ...prev, [name]: value }));
  };

  const conflict = useMemo(
    () => findConflict(existingInterviews, form.scheduled_at, application?.application_id),
    [existingInterviews, form.scheduled_at, application?.application_id]
  );

  const handleSubmit = (e) => {
    e.preventDefault();
    const composedNotes = buildNotes(form.panel, form.meeting_link, form.notes);
    const payload = {
      scheduled_at: form.scheduled_at,
      round: Number(form.round),
      notes: composedNotes,
    };
    const { isValid, errors: validationErrors } = validateInterviewSchedule(payload);
    if (!isValid) {
      setErrors(validationErrors);
      return;
    }
    onSave(application.application_id, form.scheduled_at, Number(form.round), composedNotes);
  };

  return (
    <form onSubmit={handleSubmit} className="space-y-4 bg-white rounded-lg shadow p-6">
      <h3 className="text-lg font-semibold">Schedule Interview</h3>
      <p className="text-sm text-gray-600">
        Applicant: {application.applicant_name || application.applicant_email}
      </p>

      <div>
        <label className="block text-sm font-medium text-gray-700">Date & Time</label>
        <input
          name="scheduled_at"
          type="datetime-local"
          value={form.scheduled_at}
          onChange={handleChange}
          className="mt-1 block w-full rounded-md border-gray-300 shadow-sm focus:border-indigo-500 focus:ring-indigo-500 sm:text-sm"
          data-testid="interview-scheduled-at"
        />
        {errors.scheduled_at && <p className="text-sm text-red-600 mt-1">{errors.scheduled_at}</p>}
      </div>

      {conflict && (
        <div
          className="rounded-md bg-yellow-50 border border-yellow-300 p-3"
          data-testid="interview-conflict-warning"
        >
          <div className="flex items-start">
            <div className="flex-shrink-0">
              <svg className="h-5 w-5 text-yellow-400" viewBox="0 0 20 20" fill="currentColor" aria-hidden="true">
                <path fillRule="evenodd" d="M8.485 2.495c.673-1.167 2.357-1.167 3.03 0l6.28 10.875c.673 1.167-.17 2.625-1.516 2.625H3.72c-1.347 0-2.189-1.458-1.515-2.625L8.485 2.495zM10 5a.75.75 0 01.75.75v3.5a.75.75 0 01-1.5 0v-3.5A.75.75 0 0110 5zm0 9a1 1 0 100-2 1 1 0 000 2z" clipRule="evenodd" />
              </svg>
            </div>
            <div className="ml-3">
              <p className="text-sm text-yellow-800">
                Conflict: {conflict.applicant_name || 'Another student'} has an interview at{' '}
                {new Date(conflict.scheduled_at).toLocaleString()}. Are you sure you want to schedule at this time?
              </p>
            </div>
          </div>
        </div>
      )}

      <div>
        <label className="block text-sm font-medium text-gray-700">Round</label>
        <input
          name="round"
          type="number"
          min="1"
          value={form.round}
          onChange={handleChange}
          className="mt-1 block w-full rounded-md border-gray-300 shadow-sm focus:border-indigo-500 focus:ring-indigo-500 sm:text-sm"
          data-testid="interview-round"
        />
        {errors.round && <p className="text-sm text-red-600 mt-1">{errors.round}</p>}
      </div>

      <div>
        <label className="block text-sm font-medium text-gray-700">Interview Panel</label>
        <input
          name="panel"
          type="text"
          value={form.panel}
          onChange={handleChange}
          placeholder="Interviewer names, comma-separated (e.g. Jane Doe, John Smith)"
          className="mt-1 block w-full rounded-md border-gray-300 shadow-sm focus:border-indigo-500 focus:ring-indigo-500 sm:text-sm"
          data-testid="interview-panel"
        />
        <p className="text-xs text-gray-500 mt-1">Comma-separated interviewer names.</p>
      </div>

      <div>
        <label className="block text-sm font-medium text-gray-700">Meeting Link (optional)</label>
        <input
          name="meeting_link"
          type="url"
          value={form.meeting_link}
          onChange={handleChange}
          placeholder="https://zoom.us/j/... or https://meet.google.com/..."
          className="mt-1 block w-full rounded-md border-gray-300 shadow-sm focus:border-indigo-500 focus:ring-indigo-500 sm:text-sm"
          data-testid="interview-meeting-link"
        />
        {errors.meeting_link && <p className="text-sm text-red-600 mt-1">{errors.meeting_link}</p>}
      </div>

      <div>
        <label className="block text-sm font-medium text-gray-700">Notes (optional)</label>
        <textarea
          name="notes"
          rows={3}
          value={form.notes}
          onChange={handleChange}
          className="mt-1 block w-full rounded-md border-gray-300 shadow-sm focus:border-indigo-500 focus:ring-indigo-500 sm:text-sm"
          data-testid="interview-notes"
        />
        {errors.notes && <p className="text-sm text-red-600 mt-1">{errors.notes}</p>}
      </div>

      <div className="flex justify-end space-x-3 pt-4">
        <button
          type="button"
          onClick={onCancel}
          disabled={loading}
          className="px-4 py-2 border border-gray-300 rounded-md text-sm font-medium text-gray-700 bg-white hover:bg-gray-50 disabled:opacity-50"
        >
          Cancel
        </button>
        <button
          type="submit"
          disabled={loading}
          className="px-4 py-2 border border-transparent rounded-md shadow-sm text-sm font-medium text-white bg-ocean-600 hover:bg-ocean-700 disabled:opacity-50"
          data-testid="interview-schedule-save"
        >
          {loading ? 'Saving...' : 'Schedule'}
        </button>
      </div>
    </form>
  );
}
