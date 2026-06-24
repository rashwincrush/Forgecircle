/**
 * InterviewScheduleForm — Schedule or reschedule an interview
 * FADOS V4 Phase 2
 */

import React, { useState } from 'react';
import { validateInterviewSchedule } from '../../utils/placementValidation';

const INITIAL = {
  scheduled_at: '',
  round: 1,
  notes: '',
};

export default function InterviewScheduleForm({ application, onSave, onCancel, loading }) {
  const [form, setForm] = useState(INITIAL);
  const [errors, setErrors] = useState({});

  const handleChange = (e) => {
    const { name, value } = e.target;
    setForm((prev) => ({ ...prev, [name]: value }));
  };

  const handleSubmit = (e) => {
    e.preventDefault();
    const payload = {
      ...form,
      round: Number(form.round),
    };
    const { isValid, errors: validationErrors } = validateInterviewSchedule(payload);
    if (!isValid) {
      setErrors(validationErrors);
      return;
    }
    onSave(application.application_id, form.scheduled_at, Number(form.round), form.notes);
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
          className="px-4 py-2 border border-transparent rounded-md shadow-sm text-sm font-medium text-white bg-indigo-600 hover:bg-indigo-700 disabled:opacity-50"
          data-testid="interview-schedule-save"
        >
          {loading ? 'Saving...' : 'Schedule'}
        </button>
      </div>
    </form>
  );
}
