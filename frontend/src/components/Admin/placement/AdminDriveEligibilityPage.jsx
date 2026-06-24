/**
 * AdminDriveEligibilityPage — Eligibility rules + eligible-student preview
 * FADOS V4 Phase 2
 */

import React, { useEffect, useState, useCallback } from 'react';
import { useParams, Link } from 'react-router-dom';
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
import PlacementFeatureGate from '../../Placement/PlacementFeatureGate';
import EligibilityRuleForm from '../../Placement/EligibilityRuleForm';

export default function AdminDriveEligibilityPage() {
  const { id } = useParams();
  const { addNotification } = useNotification();
  const [drive, setDrive] = useState(null);
  const [jobs, setJobs] = useState([]);
  const [rules, setRules] = useState([]);
  const [loading, setLoading] = useState(true);
  const [saving, setSaving] = useState(false);
  const [editingRule, setEditingRule] = useState(null);
  const [preview, setPreview] = useState(null);
  const [previewJobId, setPreviewJobId] = useState('');
  const [previewLoading, setPreviewLoading] = useState(false);

  const loadAll = useCallback(async () => {
    setLoading(true);
    const [driveRes, jobsRes, rulesRes] = await Promise.all([
      fetchPlacementDrive(id),
      fetchDriveJobs(id),
      fetchEligibilityRules(id),
    ]);

    if (driveRes.error) {
      addNotification('Failed to load drive', 'error');
    } else {
      setDrive(driveRes.data);
    }

    if (jobsRes.error) {
      addNotification('Failed to load jobs', 'error');
    } else {
      setJobs(jobsRes.data || []);
    }

    if (rulesRes.error) {
      addNotification('Failed to load eligibility rules', 'error');
    } else {
      setRules(rulesRes.data || []);
    }
    setLoading(false);
  }, [id, addNotification]);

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
      addNotification(`Failed to save rule: ${error.message}`, 'error');
    } else {
      addNotification('Rule saved', 'success');
      setEditingRule(null);
      loadAll();
    }
  };

  const handleDelete = async (ruleId) => {
    if (!window.confirm('Delete this eligibility rule?')) return;
    const { error } = await deleteEligibilityRule(ruleId);
    if (error) {
      addNotification(`Failed to delete rule: ${error.message}`, 'error');
    } else {
      addNotification('Rule deleted', 'success');
      loadAll();
    }
  };

  const handlePreview = async () => {
    setPreviewLoading(true);
    const jobId = previewJobId || null;
    const { data, error } = await fetchEligibleStudentsForDrive(id, jobId);
    setPreviewLoading(false);
    if (error) {
      addNotification(`Failed to load preview: ${error.message}`, 'error');
      setPreview(null);
    } else {
      setPreview(data || []);
    }
  };

  if (loading) {
    return (
      <div className="flex justify-center py-12">
        <div className="animate-spin rounded-full h-8 w-8 border-b-2 border-indigo-500"></div>
      </div>
    );
  }

  return (
    <PlacementFeatureGate>
      <div className="container mx-auto p-4 space-y-6">
        <div className="flex justify-between items-center mb-6">
          <div>
            <h1 className="text-2xl font-bold">Eligibility Rules</h1>
            {drive && <p className="text-sm text-gray-600">{drive.title}</p>}
          </div>
          <div className="space-x-2">
            <Link to={`/admin/placement-drives/${id}`} className="text-gray-600 hover:text-gray-900">← Back</Link>
          </div>
        </div>

        <div className="bg-white rounded-lg shadow p-6">
          <div className="flex justify-between items-center mb-4">
            <h2 className="text-lg font-semibold">Rules</h2>
            {!editingRule && (
              <button
                onClick={() => setEditingRule({})}
                className="px-3 py-1 rounded-md text-sm font-medium text-white bg-indigo-600 hover:bg-indigo-700"
                data-testid="add-eligibility-rule"
              >
                Add Rule
              </button>
            )}
          </div>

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

          {rules.length === 0 ? (
            <p className="text-gray-500">No eligibility rules yet.</p>
          ) : (
            <ul className="divide-y divide-gray-200">
              {rules.map((rule) => (
                <li key={rule.id} className="py-4 flex justify-between items-start">
                  <div>
                    <div className="text-sm font-medium text-gray-900">{rule.rule_name}</div>
                    <div className="text-xs text-gray-500">
                      {rule.min_cgpa !== null && <>Min CGPA: {rule.min_cgpa}</>}
                      {rule.max_backlogs !== null && <> · Max backlogs: {rule.max_backlogs}</>}
                      {rule.eligible_departments?.length > 0 && <> · Depts: {rule.eligible_departments.join(', ')}</>}
                      {rule.eligible_batches?.length > 0 && <> · Batches: {rule.eligible_batches.join(', ')}</>}
                    </div>
                    <div className="text-xs text-gray-500 mt-1">
                      {rule.manual_override_allowed ? 'Manual override allowed' : 'No manual override'}
                      {' · '}
                      {rule.is_active ? 'Active' : 'Inactive'}
                    </div>
                  </div>
                  <div className="space-x-2">
                    <button
                      onClick={() => setEditingRule(rule)}
                      className="text-indigo-600 hover:text-indigo-900 text-sm"
                      data-testid={`edit-rule-${rule.id}`}
                    >
                      Edit
                    </button>
                    <button
                      onClick={() => handleDelete(rule.id)}
                      className="text-red-600 hover:text-red-900 text-sm"
                      data-testid={`delete-rule-${rule.id}`}
                    >
                      Delete
                    </button>
                  </div>
                </li>
              ))}
            </ul>
          )}
        </div>

        <div className="bg-white rounded-lg shadow p-6">
          <h2 className="text-lg font-semibold mb-4">Preview Eligible Students</h2>
          <div className="flex space-x-3 mb-4">
            <select
              value={previewJobId}
              onChange={(e) => setPreviewJobId(e.target.value)}
              className="rounded-md border-gray-300 shadow-sm focus:border-indigo-500 focus:ring-indigo-500 sm:text-sm"
              data-testid="preview-job-select"
            >
              <option value="">All jobs in drive</option>
              {jobs.map((job) => (
                <option key={job.id} value={job.id}>{job.title}</option>
              ))}
            </select>
            <button
              onClick={handlePreview}
              disabled={previewLoading}
              className="px-4 py-2 border border-transparent rounded-md shadow-sm text-sm font-medium text-white bg-indigo-600 hover:bg-indigo-700 disabled:opacity-50"
              data-testid="preview-eligible-button"
            >
              {previewLoading ? 'Loading...' : 'Preview'}
            </button>
          </div>

          {preview && (
            <div className="overflow-x-auto">
              <table className="min-w-full divide-y divide-gray-200">
                <thead className="bg-gray-50">
                  <tr>
                    <th className="px-4 py-2 text-left text-xs font-medium text-gray-500 uppercase">Student</th>
                    <th className="px-4 py-2 text-left text-xs font-medium text-gray-500 uppercase">Department</th>
                    <th className="px-4 py-2 text-left text-xs font-medium text-gray-500 uppercase">Batch</th>
                    <th className="px-4 py-2 text-left text-xs font-medium text-gray-500 uppercase">CGPA</th>
                    <th className="px-4 py-2 text-left text-xs font-medium text-gray-500 uppercase">Eligible</th>
                  </tr>
                </thead>
                <tbody className="bg-white divide-y divide-gray-200">
                  {preview.length === 0 && (
                    <tr>
                      <td colSpan={5} className="px-4 py-4 text-center text-gray-500">No matching students.</td>
                    </tr>
                  )}
                  {preview.map((student) => (
                    <tr key={student.profile_id}>
                      <td className="px-4 py-2 text-sm text-gray-900">{student.full_name || student.email}</td>
                      <td className="px-4 py-2 text-sm text-gray-500">{student.department || '—'}</td>
                      <td className="px-4 py-2 text-sm text-gray-500">{student.batch || '—'}</td>
                      <td className="px-4 py-2 text-sm text-gray-500">{student.cgpa ?? '—'}</td>
                      <td className="px-4 py-2 text-sm text-gray-500">{student.is_eligible ? 'Yes' : 'No'}</td>
                    </tr>
                  ))}
                </tbody>
              </table>
            </div>
          )}
        </div>
      </div>
    </PlacementFeatureGate>
  );
}
