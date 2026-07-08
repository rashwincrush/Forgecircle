/**
 * EligibilityRuleForm — Create/edit deterministic placement eligibility rule
 * FADOS V4 Phase 2 / Design System Refresh
 */

import React, { useState, useEffect } from 'react';
import { validateEligibilityRule, formatStringArray } from '../../utils/placementValidation';
import { Button } from '../ui/button';
import {
  Card,
  CardHeader,
  CardTitle,
  CardContent,
  CardFooter,
} from '../ui/card';
import { FormInput, FormSelect, FormCheckbox } from '../Admin/placement/shared';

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
    if (errors[name]) {
      setErrors((prev) => ({ ...prev, [name]: undefined }));
    }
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

  const jobOptions = [
    { value: '', label: 'All jobs in this drive' },
    ...(jobs || []).map((job) => ({ value: job.id, label: job.title })),
  ];

  return (
    <Card>
      <form onSubmit={handleSubmit}>
        <CardHeader>
          <CardTitle>{isEditing ? 'Edit Eligibility Rule' : 'New Eligibility Rule'}</CardTitle>
        </CardHeader>
        <CardContent className="space-y-6">
          <FormInput
            label="Rule Name"
            name="rule_name"
            placeholder="e.g., CSE 2026 batch with 7.5 CGPA"
            value={form.rule_name}
            onChange={handleChange}
            data-testid="eligibility-rule-name"
            error={errors.rule_name}
            className="md:col-span-2"
          />

          <FormSelect
            label="Applies to Job"
            name="job_id"
            options={jobOptions}
            value={form.job_id}
            onChange={handleChange}
            data-testid="eligibility-rule-job"
            hint="Leave as “All jobs” to apply this rule across the entire drive."
          />

          <div className="grid grid-cols-1 sm:grid-cols-2 gap-6">
            <FormInput
              label="Minimum CGPA"
              name="min_cgpa"
              type="number"
              step="0.01"
              min="0"
              max="10"
              placeholder="e.g., 7.5"
              value={form.min_cgpa}
              onChange={handleChange}
              data-testid="eligibility-rule-cgpa"
              error={errors.min_cgpa}
              hint="Leave blank to allow any CGPA."
            />

            <FormInput
              label="Maximum Backlogs"
              name="max_backlogs"
              type="number"
              min="0"
              placeholder="e.g., 0"
              value={form.max_backlogs}
              onChange={handleChange}
              data-testid="eligibility-rule-backlogs"
              error={errors.max_backlogs}
              hint="Leave blank to allow any number of backlogs."
            />
          </div>

          <FormInput
            label="Eligible Departments"
            name="eligible_departments"
            placeholder="e.g., CSE, ECE, Mechanical"
            value={form.eligible_departments}
            onChange={handleChange}
            data-testid="eligibility-rule-departments"
            error={errors.eligible_departments}
            hint="Comma-separated department codes."
          />

          <FormInput
            label="Eligible Batches"
            name="eligible_batches"
            placeholder="e.g., 2026, 2027"
            value={form.eligible_batches}
            onChange={handleChange}
            data-testid="eligibility-rule-batches"
            error={errors.eligible_batches}
            hint="Comma-separated graduating years."
          />

          <div className="grid grid-cols-1 sm:grid-cols-2 gap-4 pt-2">
            <FormCheckbox
              name="manual_override_allowed"
              label="Allow manual override"
              hint="Admins can mark an ineligible student as eligible."
              checked={form.manual_override_allowed}
              onChange={handleChange}
              data-testid="eligibility-rule-override"
            />
            <FormCheckbox
              name="is_active"
              label="Active"
              hint="Inactive rules are ignored when evaluating eligibility."
              checked={form.is_active}
              onChange={handleChange}
              data-testid="eligibility-rule-active"
            />
          </div>
        </CardContent>
        <CardFooter className="flex justify-end gap-3 border-t border-gray-100 pt-6">
          <Button type="button" onClick={onCancel} variant="outline" disabled={loading}>
            Cancel
          </Button>
          <Button type="submit" disabled={loading} data-testid="eligibility-rule-save">
            {loading ? 'Saving...' : 'Save Rule'}
          </Button>
        </CardFooter>
      </form>
    </Card>
  );
}
