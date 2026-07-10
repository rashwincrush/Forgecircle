/**
 * AdminDriveEligibilityPage — Eligibility rules + eligible-student preview
 * FADOS V4 Phase 2 / Design System Refresh
 */

import React, { useEffect, useState, useCallback } from 'react';
import { useParams } from 'react-router-dom';
import {
  fetchPlacementDrive,
  fetchDriveJobs,
  fetchEligibilityRules,
  createEligibilityRule,
  updateEligibilityRule,
  deleteEligibilityRule,
  fetchEligibleStudentsForDrive,
} from '../../../api/placementApi';
import { useNotification } from '../../../hooks/useNotification';
import { Button } from '../../../components/ui/button';
import {
  Card,
  CardHeader,
  CardTitle,
  CardDescription,
  CardContent,
} from '../../../components/ui/card';
import {
  AdminPageHeader,
  StatusBadge,
  EmptyState,
  FormSelect,
} from './shared';
import PlacementFeatureGate from '../../Placement/PlacementFeatureGate';
import EligibilityRuleForm from '../../Placement/EligibilityRuleForm';
import { ConfirmationDialog } from '../../shared';
import {
  ClipboardDocumentListIcon,
  PlusIcon,
  PencilIcon,
  TrashIcon,
  UsersIcon,
  MagnifyingGlassIcon,
} from '@heroicons/react/24/outline';

export default function AdminDriveEligibilityPage() {
  const { id } = useParams();
  const { showSuccess, showError } = useNotification();
  const [drive, setDrive] = useState(null);
  const [jobs, setJobs] = useState([]);
  const [rules, setRules] = useState([]);
  const [loading, setLoading] = useState(true);
  const [saving, setSaving] = useState(false);
  const [editingRule, setEditingRule] = useState(null);
  const [preview, setPreview] = useState(null);
  const [previewJobId, setPreviewJobId] = useState('');
  const [previewLoading, setPreviewLoading] = useState(false);
  const [confirmDelete, setConfirmDelete] = useState(null);

  const loadAll = useCallback(async () => {
    setLoading(true);
    const [driveRes, jobsRes, rulesRes] = await Promise.all([
      fetchPlacementDrive(id),
      fetchDriveJobs(id),
      fetchEligibilityRules(id),
    ]);

    if (driveRes.error) {
      showError('Failed to load drive');
    } else {
      setDrive(driveRes.data);
    }

    if (jobsRes.error) {
      showError('Failed to load jobs');
    } else {
      setJobs(jobsRes.data || []);
    }

    if (rulesRes.error) {
      showError('Failed to load eligibility rules');
    } else {
      setRules(rulesRes.data || []);
    }
    setLoading(false);
  }, [id, showError]);

  useEffect(() => {
    loadAll();
  }, [loadAll]);

  const handleSave = async (payload) => {
    setSaving(true);
    const { error } = editingRule?.id
      ? await updateEligibilityRule(editingRule.id, payload)
      : await createEligibilityRule(payload);
    setSaving(false);

    if (error) {
      showError(`Failed to save rule: ${error.message}`);
    } else {
      showSuccess('Rule saved');
      setEditingRule(null);
      loadAll();
    }
  };

  const handleDelete = async (ruleId) => {
    const { error } = await deleteEligibilityRule(ruleId);
    if (error) {
      showError(`Failed to delete rule: ${error.message}`);
    } else {
      showSuccess('Rule deleted');
      loadAll();
    }
  };

  const handlePreview = async () => {
    setPreviewLoading(true);
    const jobId = previewJobId || null;
    const { data, error } = await fetchEligibleStudentsForDrive(id, jobId);
    setPreviewLoading(false);
    if (error) {
      showError(`Failed to load preview: ${error.message}`);
      setPreview(null);
    } else {
      setPreview(data || []);
    }
  };

  if (loading) {
    return (
      <div className="flex justify-center py-12">
        <div className="animate-spin rounded-full h-8 w-8 border-b-2 border-ocean-500"></div>
      </div>
    );
  }

  const jobOptions = [
    { value: '', label: 'All jobs in drive' },
    ...(jobs || []).map((job) => ({ value: job.id, label: job.title })),
  ];

  return (
    <PlacementFeatureGate>
      <div className="container mx-auto p-4 space-y-6">
        <AdminPageHeader
          title="Eligibility Rules"
          subtitle={drive?.title}
          backTo={`/admin/placement-drives/${id}`}
          backLabel="Back to drive"
          actions={
            !editingRule && (
              <Button onClick={() => setEditingRule({})} data-testid="add-eligibility-rule">
                <PlusIcon className="w-4 h-4 mr-1" />
                Add Rule
              </Button>
            )
          }
        />

        {editingRule && (
          <div className="mb-6">
            <EligibilityRuleForm
              driveId={id}
              jobs={jobs}
              existing={editingRule.id ? editingRule : null}
              onSave={handleSave}
              onCancel={() => setEditingRule(null)}
              loading={saving}
            />
          </div>
        )}

        <div className="grid grid-cols-1 xl:grid-cols-3 gap-6">
          {/* Rules column */}
          <div className="xl:col-span-2 space-y-6">
            <Card>
              <CardHeader>
                <CardTitle className="flex items-center gap-2">
                  <ClipboardDocumentListIcon className="w-5 h-5 text-ocean-500" />
                  Rules
                </CardTitle>
                <CardDescription>
                  Eligibility criteria that determine which students can apply to jobs in this drive.
                </CardDescription>
              </CardHeader>
              <CardContent>
                {rules.length === 0 ? (
                  <EmptyState
                    title="No eligibility rules yet"
                    description="Add a rule to start filtering students by CGPA, backlogs, department, and batch."
                    action={
                      <Button onClick={() => setEditingRule({})} size="sm" data-testid="add-eligibility-rule-empty">
                        <PlusIcon className="w-4 h-4 mr-1" />
                        Add Rule
                      </Button>
                    }
                  />
                ) : (
                  <ul className="divide-y divide-gray-100">
                    {rules.map((rule) => (
                      <li key={rule.id} className="py-4 flex flex-col sm:flex-row sm:items-start sm:justify-between gap-3">
                        <div className="min-w-0">
                          <div className="flex flex-wrap items-center gap-2">
                            <span className="text-sm font-semibold text-gray-900">{rule.rule_name}</span>
                            <StatusBadge status={rule.is_active ? 'Active' : 'Inactive'} />
                            {rule.manual_override_allowed && (
                              <span className="inline-flex items-center px-2 py-0.5 rounded text-xs font-medium bg-blue-50 text-blue-700">
                                Override allowed
                              </span>
                            )}
                          </div>
                          <div className="text-xs text-gray-500 mt-1.5 flex flex-wrap gap-x-3 gap-y-1">
                            {rule.min_cgpa !== null && <span>Min CGPA: {rule.min_cgpa}</span>}
                            {rule.max_backlogs !== null && <span>Max backlogs: {rule.max_backlogs}</span>}
                            {rule.eligible_departments?.length > 0 && (
                              <span>Depts: {rule.eligible_departments.join(', ')}</span>
                            )}
                            {rule.eligible_batches?.length > 0 && (
                              <span>Batches: {rule.eligible_batches.join(', ')}</span>
                            )}
                            {rule.min_cgpa === null &&
                              rule.max_backlogs === null &&
                              rule.eligible_departments?.length === 0 &&
                              rule.eligible_batches?.length === 0 && <span>No criteria set</span>}
                          </div>
                        </div>
                        <div className="flex items-center gap-2 self-start">
                          <Button
                            onClick={() => setEditingRule(rule)}
                            variant="ghost"
                            size="sm"
                            className="text-ocean-600 hover:text-ocean-700 hover:bg-ocean-50"
                            data-testid={`edit-rule-${rule.id}`}
                          >
                            <PencilIcon className="w-4 h-4 mr-1" />
                            Edit
                          </Button>
                          <Button
                            onClick={() => setConfirmDelete(rule)}
                            variant="ghost"
                            size="sm"
                            className="text-red-600 hover:text-red-700 hover:bg-red-50"
                            data-testid={`delete-rule-${rule.id}`}
                          >
                            <TrashIcon className="w-4 h-4 mr-1" />
                            Delete
                          </Button>
                        </div>
                      </li>
                    ))}
                  </ul>
                )}
              </CardContent>
            </Card>
          </div>

          {/* Preview column */}
          <div className="space-y-6">
            <Card>
              <CardHeader>
                <CardTitle className="flex items-center gap-2">
                  <UsersIcon className="w-5 h-5 text-ocean-500" />
                  Preview Eligible Students
                </CardTitle>
                <CardDescription>
                  See which students currently match the active rules.
                </CardDescription>
              </CardHeader>
              <CardContent className="space-y-4">
                <div className="flex flex-col sm:flex-row gap-3">
                  <FormSelect
                    label="Job"
                    name="previewJobId"
                    options={jobOptions}
                    value={previewJobId}
                    onChange={(e) => setPreviewJobId(e.target.value)}
                    data-testid="preview-job-select"
                    className="flex-1"
                  />
                  <div className="flex items-end">
                    <Button
                      onClick={handlePreview}
                      disabled={previewLoading}
                      data-testid="preview-eligible-button"
                    >
                      <MagnifyingGlassIcon className="w-4 h-4 mr-1" />
                      {previewLoading ? 'Loading...' : 'Preview'}
                    </Button>
                  </div>
                </div>

                {preview && (
                  <div className="overflow-x-auto -mx-6 px-6">
                    <table className="min-w-full divide-y divide-gray-100">
                      <thead className="bg-gray-50">
                        <tr>
                          <th scope="col" className="px-3 py-2 text-left text-xs font-semibold text-gray-500 uppercase tracking-wider">Student</th>
                          <th scope="col" className="px-3 py-2 text-left text-xs font-semibold text-gray-500 uppercase tracking-wider">Dept</th>
                          <th scope="col" className="px-3 py-2 text-left text-xs font-semibold text-gray-500 uppercase tracking-wider">Batch</th>
                          <th scope="col" className="px-3 py-2 text-left text-xs font-semibold text-gray-500 uppercase tracking-wider">CGPA</th>
                          <th scope="col" className="px-3 py-2 text-left text-xs font-semibold text-gray-500 uppercase tracking-wider">Eligible</th>
                        </tr>
                      </thead>
                      <tbody className="bg-white divide-y divide-gray-100">
                        {preview.length === 0 && (
                          <tr>
                            <td colSpan={5} className="px-3 py-4 text-center text-sm text-gray-500">
                              No matching students.
                            </td>
                          </tr>
                        )}
                        {preview.map((student) => (
                          <tr key={student.profile_id}>
                            <td className="px-3 py-2 text-sm text-gray-900">
                              <div className="font-medium">{student.full_name || '—'}</div>
                              <div className="text-xs text-gray-500">{student.email}</div>
                            </td>
                            <td className="px-3 py-2 text-sm text-gray-500">{student.department || '—'}</td>
                            <td className="px-3 py-2 text-sm text-gray-500">{student.batch || '—'}</td>
                            <td className="px-3 py-2 text-sm text-gray-500">{student.cgpa ?? '—'}</td>
                            <td className="px-3 py-2 text-sm">
                              <StatusBadge status={student.is_eligible ? 'open' : 'rejected'} />
                            </td>
                          </tr>
                        ))}
                      </tbody>
                    </table>
                  </div>
                )}
              </CardContent>
            </Card>
          </div>
        </div>
      </div>

      {/* Delete Eligibility Rule Confirmation */}
      <ConfirmationDialog
        isOpen={!!confirmDelete}
        onClose={() => setConfirmDelete(null)}
        onConfirm={async () => {
          await handleDelete(confirmDelete.id);
          setConfirmDelete(null);
        }}
        title="Delete Eligibility Rule"
        description="This will remove the eligibility rule. Students who matched this rule may no longer be eligible for the drive."
        confirmText="Delete Rule"
        variant="danger"
        itemName={confirmDelete?.rule_name}
      />
    </PlacementFeatureGate>
  );
}
