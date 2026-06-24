/**
 * EligibilityRuleForm — Create/edit deterministic placement eligibility rule
 * FADOS V4 Phase 2
 */

import React, { useState, useEffect } from 'react';
import { validateEligibilityRule, formatStringArray } from '../../utils/placementValidation';

const INITIAL = {
  rule_name: '',
  job_id: '',
  min_cgpa: '',
  max_backlogs: '',
  eligible_departments: '',
  eligible_batches: '',
  manual_override_allowed: false,
  is_active: true,
};

export default function EligibilityRuleForm({ driveId, jobs, existing, onSave, onCancel, loading }) {
  const [form, setForm] = useState(INITIAL);
  const [errors, setErrors] = useState({});
  const isEditing = Boolean(existing?.id);

  useEffect(() => {
    if (existing) {
      setForm({
        rule_name: existing.rule_name || '',
        job_id: existing.job_id || '',
        min_cgpa: existing.min_cgpa ?? '',
        max_backlogs: existing.max_backlogs ?? '',
        eligible_departments: Array.isArray(existing.eligible_departments)
          ? existing.eligible_departments.join(', ')
          : existing.eligible_departments || '',
        eligible_batches: Array.isArray(existing.eligible_batches)
          ? existing.eligible_batches.join(', ')
          : existing.eligible_batches || '',
        manual_override_allowed: existing.manual_override_allowed || false,
        is_active: existing.is_active !== false,
      });
    } else {
      setForm(INITIAL);
    }
    setErrors({});
  }, [existing]);

  const handleChange = (e) => {
    const { name, value, type, checked } = e.target;
    setForm((prev) => ({
      ...prev,
      [name]: type === 'checkbox' ? checked : value,
    }));
  };

  const handleSubmit = (e) => {
    e.preventDefault();
    const payload = {
      ...form,
      placement_drive_id: driveId,
      min_cgpa: form.min_cgpa === '' ? null : Number(form.min_cgpa),
      max_backlogs: form.max_backlogs === '' ? null : Number(form.max_backlogs),
      eligible_departments: formatStringArray(form.eligible_departments),
      eligible_batches: formatStringArray(form.eligible_batches),
    };

    if (payload.job_id === '') {
      payload.job_id = null;
    }

    const { isValid, errors: validationErrors } = validateEligibilityRule(payload);
    if (!isValid) {
      setErrors(validationErrors);
      return;
    }

    onSave(payload);
  };

  return (
    <form onSubmit={handleSubmit} className="space-y-4 bg-white rounded-lg shadow p-6">
      <h3 className="text-lg font-semibold">
        {isEditing ? 'Edit Eligibility Rule' : 'New Eligibility Rule'}
      </h3>

      <div>
        <label className="block text-sm font-medium text-gray-700">Rule Name</label>
        <input
          name="rule_name"
          type="text"
          value={form.rule_name}
          onChange={handleChange}
          className="mt-1 block w-full rounded-md border-gray-300 shadow-sm focus:border-indigo-500 focus:ring-indigo-500 sm:text-sm"
          data-testid="eligibility-rule-name"
        />
        {errors.rule_name && <p className="text-sm text-red-600 mt-1">{errors.rule_name}</p>}
      </div>

      <div>
        <label className="block text-sm font-medium text-gray-700">Applies to Job (optional)</label>
        <select
          name="job_id"
          value={form.job_id}
          onChange={handleChange}
          className="mt-1 block w-full rounded-md border-gray-300 shadow-sm focus:border-indigo-500 focus:ring-indigo-500 sm:text-sm"
          data-testid="eligibility-rule-job"
        >
          <option value="">All jobs in this drive</option>
          {jobs.map((job) => (
            <option key={job.id} value={job.id}>{job.title}</option>
          ))}
        </select>
      </div>

      <div className="grid grid-cols-1 md:grid-cols-2 gap-4">
        <div>
          <label className="block text-sm font-medium text-gray-700">Minimum CGPA</label>
          <input
            name="min_cgpa"
            type="number"
            step="0.01"
            min="0"
            max="10"
            value={form.min_cgpa}
            onChange={handleChange}
            className="mt-1 block w-full rounded-md border-gray-300 shadow-sm focus:border-indigo-500 focus:ring-indigo-500 sm:text-sm"
            data-testid="eligibility-rule-cgpa"
          />
          {errors.min_cgpa && <p className="text-sm text-red-600 mt-1">{errors.min_cgpa}</p>}
        </div>

        <div>
          <label className="block text-sm font-medium text-gray-700">Maximum Backlogs</label>
          <input
            name="max_backlogs"
            type="number"
            min="0"
            value={form.max_backlogs}
            onChange={handleChange}
            className="mt-1 block w-full rounded-md border-gray-300 shadow-sm focus:border-indigo-500 focus:ring-indigo-500 sm:text-sm"
            data-testid="eligibility-rule-backlogs"
          />
          {errors.max_backlogs && <p className="text-sm text-red-600 mt-1">{errors.max_backlogs}</p>}
        </div>
      </div>

      <div>
        <label className="block text-sm font-medium text-gray-700">Eligible Departments (comma-separated)</label>
        <input
          name="eligible_departments"
          type="text"
          value={form.eligible_departments}
          onChange={handleChange}
          placeholder="e.g. CSE, ECE, Mechanical"
          className="mt-1 block w-full rounded-md border-gray-300 shadow-sm focus:border-indigo-500 focus:ring-indigo-500 sm:text-sm"
          data-testid="eligibility-rule-departments"
        />
        {errors.eligible_departments && <p className="text-sm text-red-600 mt-1">{errors.eligible_departments}</p>}
      </div>

      <div>
        <label className="block text-sm font-medium text-gray-700">Eligible Batches (comma-separated)</label>
        <input
          name="eligible_batches"
          type="text"
          value={form.eligible_batches}
          onChange={handleChange}
          placeholder="e.g. 2026, 2027"
          className="mt-1 block w-full rounded-md border-gray-300 shadow-sm focus:border-indigo-500 focus:ring-indigo-500 sm:text-sm"
          data-testid="eligibility-rule-batches"
        />
        {errors.eligible_batches && <p className="text-sm text-red-600 mt-1">{errors.eligible_batches}</p>}
      </div>

      <div className="flex items-center space-x-4">
        <label className="flex items-center">
          <input
            name="manual_override_allowed"
            type="checkbox"
            checked={form.manual_override_allowed}
            onChange={handleChange}
            className="rounded border-gray-300 text-indigo-600 focus:ring-indigo-500"
            data-testid="eligibility-rule-override"
          />
          <span className="ml-2 text-sm text-gray-700">Allow manual override</span>
        </label>

        <label className="flex items-center">
          <input
            name="is_active"
            type="checkbox"
            checked={form.is_active}
            onChange={handleChange}
            className="rounded border-gray-300 text-indigo-600 focus:ring-indigo-500"
            data-testid="eligibility-rule-active"
          />
          <span className="ml-2 text-sm text-gray-700">Active</span>
        </label>
      </div>

      <div className="flex justify-end space-x-3 pt-4">
        <button
          type="button"
          onClick={onCancel}
          className="px-4 py-2 border border-gray-300 rounded-md text-sm font-medium text-gray-700 bg-white hover:bg-gray-50"
          disabled={loading}
        >
          Cancel
        </button>
        <button
          type="submit"
          disabled={loading}
          className="px-4 py-2 border border-transparent rounded-md shadow-sm text-sm font-medium text-white bg-indigo-600 hover:bg-indigo-700 disabled:opacity-50"
          data-testid="eligibility-rule-save"
        >
          {loading ? 'Saving...' : 'Save Rule'}
        </button>
      </div>
    </form>
  );
}
