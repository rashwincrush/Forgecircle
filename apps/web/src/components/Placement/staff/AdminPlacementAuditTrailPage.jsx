/**
 * AdminPlacementAuditTrailPage — View placement activity events (A4 fix)
 * ForgeRouter V4 Phase 5
 *
 * Shows the audit trail for placement actions: who changed drive status,
 * who shortlisted whom, who created offers, etc.
 */

import React, { useEffect, useState } from 'react';
import { fetchPlacementAuditTrail } from '../../../api/placementApi';
import { useNotification } from '../../../hooks/useNotification';
import { usePermissions } from '../../../hooks/usePermissions';

const ACTION_LABELS = {
  placement_pipeline_status_update: 'Status Update',
  placement_interview_schedule: 'Interview Scheduled',
  placement_interview_feedback: 'Interview Feedback',
  placement_offer_created: 'Offer Created',
  placement_offer_responded: 'Offer Response',
  placement_offer_withdrawn: 'Offer Withdrawn',
  placement_application_submitted: 'Application Submitted',
  placement_application_withdrawn: 'Application Withdrawn',
  placement_drive_applicants_view: 'Applicants Viewed',
  placement_drive_auto_closed: 'Drive Auto-Closed',
  placement_drive_job_deactivated: 'Job Deactivated',
  placement_eligibility_changed: 'Eligibility Changed',
  placement_eligibility_override: 'Eligibility Override',
  company_status_update: 'Company Status Changed',
};

const fmtDateTime = (iso) => {
  if (!iso) return '';
  try {
    return new Date(iso).toLocaleString(undefined, {
      year: 'numeric', month: 'short', day: 'numeric',
      hour: '2-digit', minute: '2-digit',
    });
  } catch {
    return '';
  }
};

export default function AdminPlacementAuditTrailPage() {
  const [events, setEvents] = useState([]);
  const [loading, setLoading] = useState(true);
  const [filter, setFilter] = useState('all');
  const { showError } = useNotification();

  useEffect(() => {
    const load = async () => {
      setLoading(true);
      const { data, error } = await fetchPlacementAuditTrail(null, null, 100);
      if (error) {
        showError(`Failed to load audit trail: ${error.message}`);
        setEvents([]);
      } else {
        setEvents(data || []);
      }
      setLoading(false);
    };
    load();
  }, [showError]);

  const filtered = filter === 'all'
    ? events
    : events.filter((e) => e.action_code === filter);

  const uniqueActions = [...new Set(events.map((e) => e.action_code))].sort();

  // RCA-A3 fix: Defense-in-depth — verify placement staff role at component level.
  // Placement officers are NOT admins — check isPlacementStaff, not isAdminLike.
  const { isPlacementStaff } = usePermissions();
  if (!isPlacementStaff) {
    return <div className="p-6 text-center text-gray-500">You do not have permission to access this page.</div>;
  }

  return (
    <div className="space-y-6" data-testid="admin-placement-audit-trail">
      <div>
        <h1 className="text-2xl font-bold text-gray-900">Placement Audit Trail</h1>
        <p className="text-sm text-gray-500 mt-1">
          View all placement-related actions: who changed statuses, scheduled interviews, created offers, and more.
        </p>
      </div>

      {/* Filter */}
      <div className="flex items-center gap-3">
        <label className="text-sm font-medium text-gray-700">Filter by action:</label>
        <select
          value={filter}
          onChange={(e) => setFilter(e.target.value)}
          className="rounded-md border-gray-300 text-sm focus:border-indigo-500 focus:ring-indigo-500"
        >
          <option value="all">All Actions</option>
          {uniqueActions.map((action) => (
            <option key={action} value={action}>
              {ACTION_LABELS[action] || action}
            </option>
          ))}
        </select>
        <span className="text-xs text-gray-500">
          Showing {filtered.length} of {events.length} events
        </span>
      </div>

      {/* Events table */}
      {loading ? (
        <div className="flex justify-center py-12">
          <div className="animate-spin rounded-full h-6 w-6 border-b-2 border-indigo-500"></div>
        </div>
      ) : filtered.length === 0 ? (
        <div className="bg-white rounded-lg shadow p-6 text-center text-gray-500">
          No audit events found.
        </div>
      ) : (
        <div className="bg-white rounded-lg shadow overflow-hidden">
          <table className="min-w-full divide-y divide-gray-200">
            <thead className="bg-gray-50">
              <tr>
                <th className="px-4 py-3 text-left text-xs font-medium text-gray-500 uppercase">When</th>
                <th className="px-4 py-3 text-left text-xs font-medium text-gray-500 uppercase">Action</th>
                <th className="px-4 py-3 text-left text-xs font-medium text-gray-500 uppercase">Actor</th>
                <th className="px-4 py-3 text-left text-xs font-medium text-gray-500 uppercase">Entity</th>
                <th className="px-4 py-3 text-left text-xs font-medium text-gray-500 uppercase">Details</th>
              </tr>
            </thead>
            <tbody className="divide-y divide-gray-200">
              {filtered.map((evt) => (
                <tr key={evt.id} className="hover:bg-gray-50">
                  <td className="px-4 py-3 text-xs text-gray-500 whitespace-nowrap">
                    {fmtDateTime(evt.created_at)}
                  </td>
                  <td className="px-4 py-3 text-sm text-gray-900">
                    {ACTION_LABELS[evt.action_code] || evt.action_code}
                  </td>
                  <td className="px-4 py-3 text-sm text-gray-700">
                    {evt.actor?.full_name || evt.actor?.email || evt.actor_role || 'System'}
                    {evt.actor_role && (
                      <span className="ml-1 text-xs text-gray-400">({evt.actor_role})</span>
                    )}
                  </td>
                  <td className="px-4 py-3 text-xs text-gray-500">
                    {evt.entity_type}:{' '}
                    <span className="font-mono">{evt.entity_id?.slice(0, 8)}</span>
                  </td>
                  <td className="px-4 py-3 text-xs text-gray-600 max-w-md">
                    {evt.new_values && (
                      <pre className="text-xs overflow-x-auto">
                        {JSON.stringify(evt.new_values, null, 0).slice(0, 200)}
                      </pre>
                    )}
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      )}
    </div>
  );
}
