/**
 * InterviewFeedbackForm — Record interview feedback and outcome
 * ForgeRouter V4 Phase 2
 */

import React, { useState } from 'react';
import { validateInterviewFeedback, INTERVIEW_OUTCOMES } from '../../utils/placementValidation';

const OUTCOME_LABELS = {
  next_round: 'Move to next round',
  offer: 'Move to offer',
  reject: 'Reject',
  no_show: 'No-show / Reject',
};

const INITIAL = {
  feedback: '',
  outcome: '',
  round: '',
};

export default function InterviewFeedbackForm({ application, onSave, onCancel, loading }) {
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
      round: form.round === '' ? null : Number(form.round),
    };
    const { isValid, errors: validationErrors } = validateInterviewFeedback(payload);
    if (!isValid) {
      setErrors(validationErrors);
      return;
    }
    onSave(application.application_id, form.feedback, form.outcome, payload.round);
  };

  return (
    <form onSubmit={handleSubmit} className="space-y-4 bg-white rounded-lg shadow p-6">
      <h3 className="text-lg font-semibold">Record Interview Feedback</h3>
      <p className="text-sm text-gray-600">
        Applicant: {application.applicant_name || application.applicant_email}
      </p>

      <div>
        <label className="block text-sm font-medium text-gray-700">Feedback</label>
        <textarea
          name="feedback"
          rows={4}
          value={form.feedback}
          onChange={handleChange}
          className="mt-1 block w-full rounded-md border-gray-300 shadow-sm focus:border-indigo-500 focus:ring-indigo-500 sm:text-sm"
          data-testid="interview-feedback-text"
        />
        {errors.feedback && <p className="text-sm text-red-600 mt-1">{errors.feedback}</p>}
      </div>

      <div>
        <label className="block text-sm font-medium text-gray-700">Outcome</label>
        <select
          name="outcome"
          value={form.outcome}
          onChange={handleChange}
          className="mt-1 block w-full rounded-md border-gray-300 shadow-sm focus:border-indigo-500 focus:ring-indigo-500 sm:text-sm"
          data-testid="interview-feedback-outcome"
        >
          <option value="">Select outcome</option>
          {INTERVIEW_OUTCOMES.map((o) => (
            <option key={o} value={o}>{OUTCOME_LABELS[o]}</option>
          ))}
        </select>
        {errors.outcome && <p className="text-sm text-red-600 mt-1">{errors.outcome}</p>}
      </div>

      <div>
        <label className="block text-sm font-medium text-gray-700">Round (optional, defaults to current)</label>
        <input
          name="round"
          type="number"
          min="1"
          value={form.round}
          onChange={handleChange}
          className="mt-1 block w-full rounded-md border-gray-300 shadow-sm focus:border-indigo-500 focus:ring-indigo-500 sm:text-sm"
          data-testid="interview-feedback-round"
        />
        {errors.round && <p className="text-sm text-red-600 mt-1">{errors.round}</p>}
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
          data-testid="interview-feedback-save"
        >
          {loading ? 'Saving...' : 'Save Feedback'}
        </button>
      </div>
    </form>
  );
}
