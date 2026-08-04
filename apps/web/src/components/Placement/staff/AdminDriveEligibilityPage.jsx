/**
 * AdminDriveEligibilityPage — Eligibility rules + eligible-student preview
 * ForgeRouter V4 Phase 2 / Design System Refresh
 */

import React, { useEffect, useState, useCallback, useRef } from 'react';
import { useParams } from 'react-router-dom';
import {
  fetchPlacementDrive,
  fetchDriveJobs,
  fetchEligibilityRules,
  createEligibilityRule,
  updateEligibilityRule,
  deleteEligibilityRule,
  fetchEligibleStudentsForDrive,
  fetchEligibilityOverrideHistory,
} from '../../../api/placementApi';
import { useNotification } from '../../../hooks/useNotification';
import { useFeatureFlag } from '../../../hooks/useFeatureFlag';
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
import { ConfirmationDialog, FeatureUnavailable } from '../../shared';
import {
  ClipboardDocumentListIcon,
  PlusIcon,
  PencilIcon,
  TrashIcon,
  UsersIcon,
  MagnifyingGlassIcon,
  ClockIcon,
  XMarkIcon,
} from '@heroicons/react/24/outline';
import { useFocusTrap } from '../../../hooks/useFocusTrap';
import { usePermissions } from '../../../hooks/usePermissions';

/**
 * getEligibilityReason — compares a student's profile against the active
 * eligibility rules and returns a human-readable reason string explaining
 * why the student is eligible or which criteria they failed.
 *
 * @param {object} student - { cgpa, backlogs, department, batch, is_eligible }
 * @param {Array} rules - active eligibility rules
 * @returns {string} reason text
 */
function getEligibilityReason(student, rules) {
  const activeRules = (rules || []).filter((r) => r.is_active !== false);

  // If no active rules, eligibility is unconstrained
  if (activeRules.length === 0) {
    return student.is_eligible ? 'No active rules — all students eligible' : 'No active rules';
  }

  const failures = [];

  for (const rule of activeRules) {
    const ruleFailures = [];

    // CGPA check
    if (rule.min_cgpa !== null && rule.min_cgpa !== undefined) {
      const cgpa = Number(student.cgpa);
      if (Number.isNaN(cgpa) || cgpa < rule.min_cgpa) {
        ruleFailures.push(`CGPA below ${rule.min_cgpa}`);
      }
    }

    // Backlogs check
    if (rule.max_backlogs !== null && rule.max_backlogs !== undefined) {
      const backlogs = Number(student.backlogs ?? 0);
      if (backlogs > rule.max_backlogs) {
        ruleFailures.push(`Backlogs exceed ${rule.max_backlogs}`);
      }
    }

    // Department check
    if (rule.eligible_departments && rule.eligible_departments.length > 0) {
      if (!rule.eligible_departments.includes(student.department)) {
        ruleFailures.push('Department not in eligible list');
      }
    }

    // Batch check
    if (rule.eligible_batches && rule.eligible_batches.length > 0) {
      const batchStr = student.batch != null ? String(student.batch) : '';
      if (!rule.eligible_batches.includes(batchStr)) {
        ruleFailures.push('Batch not in eligible list');
      }
    }

    // If this rule has no failures, the student passes via this rule
    if (ruleFailures.length === 0) {
      return 'Meets all active rule criteria';
    }

    failures.push(...ruleFailures);
  }

  // Student failed all rules — deduplicate failures
  const uniqueFailures = [...new Set(failures)];
  return uniqueFailures.length > 0 ? uniqueFailures.join('; ') : 'Does not meet rule criteria';
}

export default function AdminDriveEligibilityPage({ embedded = false }) {
  const { id } = useParams();
  const { showSuccess, showError } = useNotification();
  // VULN-027: Gate batch eligibility with batch_eligibility_enabled
  const batchEligibilityEnabled = useFeatureFlag('batch_eligibility_enabled');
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
  const [overrideHistoryOpen, setOverrideHistoryOpen] = useState(false);
  const [overrideHistory, setOverrideHistory] = useState(null);
  const [overrideHistoryLoading, setOverrideHistoryLoading] = useState(false);

  const overrideHistoryModalRef = useRef(null);
  useFocusTrap(overrideHistoryModalRef, overrideHistoryOpen, () => setOverrideHistoryOpen(false));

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

  const handleOpenOverrideHistory = async () => {
    setOverrideHistoryOpen(true);
    setOverrideHistoryLoading(true);
    setOverrideHistory(null);
    try {
      const { data, error } = await fetchEligibilityOverrideHistory(id);

      if (error) {
        showError(`Failed to load override history: ${error.message}`);
      } else {
        setOverrideHistory(data || []);
      }
    } catch (err) {
      showError(`Failed to load override history: ${err.message}`);
    }
    setOverrideHistoryLoading(false);
  };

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

  const jobOptions = [
    { value: '', label: 'All jobs in drive' },
    ...(jobs || []).map((job) => ({ value: job.id, label: job.title })),
  ];

  return (
    <PlacementFeatureGate>
      {/* VULN-027: Batch eligibility sub-feature gate */}
      {!batchEligibilityEnabled ? (
        <FeatureUnavailable
          title="Batch Eligibility Unavailable"
          message="The Batch Eligibility feature is not enabled for your tenant."
        />
      ) : (
      <div className={embedded ? 'space-y-6' : 'container mx-auto p-4 space-y-6'}>
        {!embedded && (
          <AdminPageHeader
            title="Eligibility Rules"
            subtitle={drive?.title}
            backTo={`/placement-staff/drives/${id}`}
            backLabel="Back to drive"
            actions={
              !editingRule && (
                <div className="flex flex-wrap items-center gap-2">
                  <Button
                    onClick={handleOpenOverrideHistory}
                    variant="outline"
                    data-testid="override-history-btn"
                  >
                    <ClockIcon className="w-4 h-4 mr-1" />
                    Override History
                  </Button>
                  <Button onClick={() => setEditingRule({})} data-testid="add-eligibility-rule">
                    <PlusIcon className="w-4 h-4 mr-1" />
                    Add Rule
                  </Button>
                </div>
              )
            }
          />
        )}

        {/* Embedded mode: show action buttons inline */}
        {embedded && !editingRule && (
          <div className="flex flex-wrap items-center gap-2 justify-end">
            <Button
              onClick={handleOpenOverrideHistory}
              variant="outline"
              size="sm"
              data-testid="override-history-btn"
            >
              <ClockIcon className="w-4 h-4 mr-1" />
              Override History
            </Button>
            <Button onClick={() => setEditingRule({})} size="sm" data-testid="add-eligibility-rule">
              <PlusIcon className="w-4 h-4 mr-1" />
              Add Rule
            </Button>
          </div>
        )}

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
                          <th scope="col" className="px-3 py-2 text-left text-xs font-semibold text-gray-500 uppercase tracking-wider">Eligibility Reason</th>
                        </tr>
                      </thead>
                      <tbody className="bg-white divide-y divide-gray-100">
                        {preview.length === 0 && (
                          <tr>
                            <td colSpan={6} className="px-3 py-4 text-center text-sm text-gray-500">
                              No matching students.
                            </td>
                          </tr>
                        )}
                        {preview.map((student) => {
                          const reason = getEligibilityReason(student, rules);
                          return (
                            <tr key={student.profile_id}>
                              <td className="px-3 py-2 text-sm text-gray-900">
                                <div className="font-medium">{student.full_name || '—'}</div>
                                <div className="text-xs text-gray-500">{student.department || '—'}{student.batch ? ` · ${student.batch}` : ''}</div>
                              </td>
                              <td className="px-3 py-2 text-sm text-gray-500">{student.department || '—'}</td>
                              <td className="px-3 py-2 text-sm text-gray-500">{student.batch || '—'}</td>
                              <td className="px-3 py-2 text-sm text-gray-500">{student.cgpa ?? '—'}</td>
                              <td className="px-3 py-2 text-sm">
                                <StatusBadge status={student.is_eligible ? 'open' : 'rejected'} />
                              </td>
                              <td className="px-3 py-2 text-sm text-gray-500">
                                <span
                                  className={`text-xs ${
                                    student.is_eligible ? 'text-green-700' : 'text-red-600'
                                  }`}
                                  title={reason}
                                  data-testid={`eligibility-reason-${student.profile_id}`}
                                >
                                  {reason}
                                </span>
                              </td>
                            </tr>
                          );
                        })}
                      </tbody>
                    </table>
                  </div>
                )}
              </CardContent>
            </Card>
          </div>
        </div>
      </div>
      )}

      {/* Override History Modal */}
      {overrideHistoryOpen && (
        <div
          ref={overrideHistoryModalRef}
          className="fixed inset-0 z-[var(--fc-layer-modal-content)] overflow-y-auto"
          role="dialog"
          aria-modal="true"
          aria-label="Override History"
          aria-labelledby="override-history-title"
          data-testid="override-history-modal"
        >
          <div
            className="fixed inset-0 bg-black/40 transition-opacity"
            aria-hidden="true"
            onClick={() => setOverrideHistoryOpen(false)}
          />
          <div className="fixed inset-0 flex items-center justify-center p-4">
            <div
              className="relative bg-white rounded-xl shadow-2xl max-w-3xl w-full transform transition-all"
              onClick={(e) => e.stopPropagation()}
            >
              {/* Header */}
              <div className="flex items-center justify-between p-6 border-b border-gray-100">
                <div className="flex items-center gap-3">
                  <div className="flex-shrink-0 w-10 h-10 rounded-full bg-ocean-100 flex items-center justify-center">
                    <ClockIcon className="w-5 h-5 text-ocean-600" />
                  </div>
                  <div>
                    <h3 id="override-history-title" className="text-lg font-semibold text-gray-900">
                      Override History
                    </h3>
                    <p className="text-sm text-gray-500">
                      Eligibility overrides recorded for this drive.
                    </p>
                  </div>
                </div>
                <button
                  type="button"
                  onClick={() => setOverrideHistoryOpen(false)}
                  className="p-1 rounded-full text-gray-400 hover:text-gray-600 hover:bg-gray-100 focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-gray-500"
                  aria-label="Close override history"
                  data-testid="override-history-close"
                >
                  <XMarkIcon className="w-5 h-5" />
                </button>
              </div>

              {/* Body */}
              <div className="p-6 max-h-[60vh] overflow-y-auto">
                {overrideHistoryLoading ? (
                  <div className="flex justify-center py-12">
                    <div className="animate-spin rounded-full h-8 w-8 border-b-2 border-ocean-500"></div>
                  </div>
                ) : !overrideHistory || overrideHistory.length === 0 ? (
                  <EmptyState
                    title="No overrides recorded"
                    description="When admins manually override a student's eligibility, the history will appear here."
                  />
                ) : (
                  <div className="overflow-x-auto -mx-2 px-2">
                    <table className="min-w-full divide-y divide-gray-100">
                      <thead className="bg-gray-50">
                        <tr>
                          <th scope="col" className="px-3 py-2 text-left text-xs font-semibold text-gray-500 uppercase tracking-wider">Student</th>
                          <th scope="col" className="px-3 py-2 text-left text-xs font-semibold text-gray-500 uppercase tracking-wider">Email</th>
                          <th scope="col" className="px-3 py-2 text-left text-xs font-semibold text-gray-500 uppercase tracking-wider">Override To</th>
                          <th scope="col" className="px-3 py-2 text-left text-xs font-semibold text-gray-500 uppercase tracking-wider">Reason</th>
                          <th scope="col" className="px-3 py-2 text-left text-xs font-semibold text-gray-500 uppercase tracking-wider">Date</th>
                        </tr>
                      </thead>
                      <tbody className="bg-white divide-y divide-gray-100">
                        {overrideHistory.map((row) => {
                          const applicant = row.application?.applicant;
                          return (
                            <tr key={row.id}>
                              <td className="px-3 py-2 text-sm text-gray-900 font-medium">
                                {applicant?.full_name || '—'}
                              </td>
                              <td className="px-3 py-2 text-sm text-gray-500">
                                {applicant?.email || '—'}
                              </td>
                              <td className="px-3 py-2 text-sm">
                                <StatusBadge status={row.eligible ? 'open' : 'rejected'} />
                                <span className="ml-1 text-xs text-gray-500">
                                  {row.eligible ? 'Eligible' : 'Ineligible'}
                                </span>
                              </td>
                              <td className="px-3 py-2 text-sm text-gray-500">
                                {row.reason || '—'}
                              </td>
                              <td className="px-3 py-2 text-sm text-gray-500">
                                {row.created_at
                                  ? new Date(row.created_at).toLocaleString()
                                  : '—'}
                              </td>
                            </tr>
                          );
                        })}
                      </tbody>
                    </table>
                  </div>
                )}
              </div>
            </div>
          </div>
        </div>
      )}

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
