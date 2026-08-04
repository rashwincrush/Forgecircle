/**
 * AdminPlacementDriveCreateJobPage — Create a minimal job attached to a placement drive
 * ForgeRouter V4 Phase 1 / Design System Refresh
 */

import React, { useState } from 'react';
import { useParams, useNavigate, Link } from 'react-router-dom';
import { BriefcaseIcon } from '@heroicons/react/24/outline';
import { createPlacementJobForDrive } from '../../../api/placementApi';
import { useNotification } from '../../../hooks/useNotification';
import { Button } from '../../../components/ui/button';
import {
  Card,
  CardHeader,
  CardTitle,
  CardDescription,
  CardContent,
  CardFooter,
} from '../../../components/ui/card';
import { AdminPageHeader, FormInput, FormSelect } from './shared';
import { usePermissions } from '../../../hooks/usePermissions';

const JOB_TYPES = [
  { value: 'Full-time', label: 'Full-time' },
  { value: 'Part-time', label: 'Part-time' },
  { value: 'Internship', label: 'Internship' },
  { value: 'Contract', label: 'Contract' },
];

const EXPERIENCE_LEVELS = [
  { value: 'Entry', label: 'Entry' },
  { value: 'Mid', label: 'Mid' },
  { value: 'Senior', label: 'Senior' },
];

export default function AdminPlacementDriveCreateJobPage() {
  const { id } = useParams();
  const navigate = useNavigate();
  const { showSuccess, showError } = useNotification();
  const [formData, setFormData] = useState({
    title: '',
    location: '',
    job_type: 'Full-time',
    experience_level: 'Entry',
  });
  const [errors, setErrors] = useState({});
  const [saving, setSaving] = useState(false);

  const handleChange = (e) => {
    const { name, value } = e.target;
    setFormData((prev) => ({ ...prev, [name]: value }));
    // Clear error when user starts typing
    if (errors[name]) {
      setErrors((prev) => ({ ...prev, [name]: undefined }));
    }
  };

  const validate = () => {
    const next = {};
    if (!formData.title.trim()) {
      next.title = 'Job title is required';
    }
    setErrors(next);
    return Object.keys(next).length === 0;
  };

  const handleSubmit = async (e) => {
    e.preventDefault();
    if (!validate()) {
      showError('Please fix the errors before submitting.');
      return;
    }
    setSaving(true);
    const payload = {
      title: formData.title.trim(),
      location: formData.location || null,
      job_type: formData.job_type || 'Full-time',
      experience_level: formData.experience_level || 'Entry',
      placement_drive_id: id,
      is_active: true,
      is_approved: true,
      approval_status: 'approved',
      application_management_enabled: true,
    };
    const { error } = await createPlacementJobForDrive(payload);
    setSaving(false);
    if (error) {
      showError(`Failed to create job: ${error.message}`);
    } else {
      showSuccess('Job created and linked to drive');
      navigate(`/placement-staff/drives/${id}`);
    }
  };

  // RCA-A3 fix: Defense-in-depth — verify placement staff role at component level.
  // Placement officers are NOT admins — check isPlacementStaff, not isAdminLike.
  const { isPlacementStaff } = usePermissions();
  if (!isPlacementStaff) {
    return <div className="p-6 text-center text-gray-500">You do not have permission to access this page.</div>;
  }

  return (
    <div className="container mx-auto p-4">
      <AdminPageHeader
        title="Create Drive Job"
        subtitle="Add a new job to this placement drive."
        backTo={`/placement-staff/drives/${id}`}
        backLabel="Back to drive"
      />

      <form onSubmit={handleSubmit} className="mt-6">
        <Card>
          <CardHeader>
            <CardTitle className="flex items-center gap-2">
              <BriefcaseIcon className="w-5 h-5 text-ocean-500" />
              Job Details
            </CardTitle>
            <CardDescription>
              Enter the basic details for the job. The job will be automatically linked to the current drive.
            </CardDescription>
          </CardHeader>
          <CardContent className="space-y-6">
            <div className="grid grid-cols-1 md:grid-cols-2 gap-6">
              <FormInput
                label="Job Title"
                name="title"
                required
                placeholder="e.g., Software Engineer - 2026 Batch"
                value={formData.title}
                onChange={handleChange}
                data-testid="placement-job-title"
                error={errors.title}
                className="md:col-span-2"
              />

              <FormInput
                label="Location"
                name="location"
                placeholder="e.g., Chennai, India (or Remote)"
                value={formData.location}
                onChange={handleChange}
                data-testid="placement-job-location"
                hint="Leave blank if location is not decided yet."
              />

              <FormSelect
                label="Job Type"
                name="job_type"
                required
                options={JOB_TYPES}
                value={formData.job_type}
                onChange={handleChange}
                data-testid="placement-job-type"
              />

              <FormSelect
                label="Experience Level"
                name="experience_level"
                required
                options={EXPERIENCE_LEVELS}
                value={formData.experience_level}
                onChange={handleChange}
                data-testid="placement-job-experience"
              />
            </div>
          </CardContent>
          <CardFooter className="flex justify-end gap-3 border-t border-gray-100 pt-6">
            <Button asChild variant="outline" disabled={saving}>
              <Link to={`/placement-staff/drives/${id}`}>Cancel</Link>
            </Button>
            <Button type="submit" data-testid="placement-job-create-submit" disabled={saving}>
              {saving ? 'Creating...' : 'Create Job'}
            </Button>
          </CardFooter>
        </Card>
      </form>
    </div>
  );
}
