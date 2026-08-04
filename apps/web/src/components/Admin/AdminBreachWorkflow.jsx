import React, { useState, useEffect, useCallback, useMemo } from 'react';
import { toast } from 'react-hot-toast';
import { getMfaAal } from '../../api/auth';
import { useFeatureFlag } from '../../hooks/useFeatureFlag';
import {
  AlertTriangle, Plus, CheckCircle, Clock, XCircle, Shield, Users,
} from 'lucide-react';
import {
  getPrivacyIncidents,
  createPrivacyIncident,
  updatePrivacyIncident,
} from '../../api/privacy';
import { usePermissions } from '../../hooks/usePermissions';

const SEVERITY_COLORS = {
  low: 'bg-blue-100 text-blue-800 border-blue-200',
  medium: 'bg-slate-100 text-slate-800 border-slate-200',
  high: 'bg-slate-100 text-slate-800 border-slate-200',
  critical: 'bg-red-100 text-red-800 border-red-200',
};

const STATUS_ICONS = {
  open: <Clock className="w-4 h-4" />,
  investigating: <AlertTriangle className="w-4 h-4" />,
  contained: <Shield className="w-4 h-4" />,
  resolved: <CheckCircle className="w-4 h-4" />,
  closed: <XCircle className="w-4 h-4" />,
};

const INCIDENT_TYPES = [
  'data_breach',
  'unauthorized_access',
  'data_loss',
  'misconfiguration',
  'vendor_incident',
  'phishing',
  'other',
];

export default function AdminBreachWorkflow() {
  const breachEnabled = useFeatureFlag('breach_workflow_enabled');
  const [incidents, setIncidents] = useState([]);
  const [loading, setLoading] = useState(false);
  const [showForm, setShowForm] = useState(false);
  const [mfaVerified, setMfaVerified] = useState(false);
  const [formData, setFormData] = useState({
    incidentType: 'data_breach',
    severity: 'medium',
    summary: '',
    details: '',
    affectedUsersCount: '',
  });

  // P1-SEC: Require MFA (AAL2) for accessing breach data
  // P2 fix: Added mounted flag to prevent state update on unmounted component
  useEffect(() => {
    let mounted = true;
    const checkMfa = async () => {
      try {
        const data = await getMfaAal();
        if (mounted && data?.currentLevel === 'aal2') {
          setMfaVerified(true);
        }
      } catch {
        // MFA check failed — default to not verified
      }
    };
    if (breachEnabled) checkMfa();
    return () => { mounted = false; };
  }, [breachEnabled]);

  const loadIncidents = useCallback(async () => {
    // P1-SEC: Require MFA for breach data access
    if (!mfaVerified) {
      toast.error('Two-factor authentication (AAL2) is required to access breach data.');
      return;
    }
    setLoading(true);
    try {
      const data = await getPrivacyIncidents();
      setIncidents(data);
    } catch (err) {
      toast.error('Failed to load privacy incidents');
    } finally {
      setLoading(false);
    }
  }, [mfaVerified]);

  useEffect(() => {
    if (breachEnabled && mfaVerified) {
      loadIncidents();
    }
  }, [breachEnabled, mfaVerified, loadIncidents]);

  const handleCreate = async () => {
    if (!mfaVerified) {
      toast.error('Two-factor authentication (AAL2) is required to create breach incidents.');
      return;
    }
    if (!formData.summary.trim()) {
      toast.error('Please provide a summary');
      return;
    }
    setLoading(true);
    try {
      await createPrivacyIncident({
        incidentType: formData.incidentType,
        severity: formData.severity,
        summary: formData.summary,
        details: formData.details,
        affectedUsersCount: formData.affectedUsersCount ? parseInt(formData.affectedUsersCount, 10) : null,
      });
      toast.success('Privacy incident logged');
      setShowForm(false);
      setFormData({ incidentType: 'data_breach', severity: 'medium', summary: '', details: '', affectedUsersCount: '' });
      loadIncidents();
    } catch (err) {
      toast.error(err.message || 'Failed to log incident');
    } finally {
      setLoading(false);
    }
  };

  const handleStatusChange = async (id, newStatus) => {
    const updates = { status: newStatus };
    if (newStatus === 'resolved' || newStatus === 'closed') {
      updates.resolvedAt = new Date().toISOString();
    }
    try {
      await updatePrivacyIncident(id, updates);
      toast.success(`Incident marked as ${newStatus}`);
      loadIncidents();
    } catch (err) {
      toast.error('Failed to update incident');
    }
  };

  // P2 fix: Wrap stats in useMemo to avoid recompute on every render
  // Must be before any early return to satisfy rules-of-hooks
  const stats = useMemo(() => ({
    open: incidents.filter((i) => i.status === 'open').length,
    investigating: incidents.filter((i) => i.status === 'investigating').length,
    resolved: incidents.filter((i) => i.status === 'resolved' || i.status === 'closed').length,
    affected: incidents.reduce((sum, i) => sum + (i.affected_users_count || 0), 0),
  }), [incidents]);

  // P1 fix: Defense-in-depth — verify admin role at component level
  const { isAdminLike } = usePermissions();
  if (!isAdminLike) {
    return <div className="p-6 text-center text-gray-500">You do not have permission to access this page.</div>;
  }

  if (!breachEnabled) {
    return (
      <div className="max-w-4xl mx-auto p-6">
        <div className="text-center py-12">
          <AlertTriangle className="w-12 h-12 text-gray-400 mx-auto mb-4" />
          <h2 className="text-xl font-bold text-gray-900 mb-2">Breach Workflow Not Enabled</h2>
          <p className="text-gray-600">Enable the <code className="bg-gray-100 px-1.5 py-0.5 rounded text-sm">breach_workflow_enabled</code> feature flag to use this feature.</p>
        </div>
      </div>
    );
  }

  return (
    <div className="max-w-5xl mx-auto p-6">
      {/* Header */}
      <div className="flex items-center justify-between mb-6">
        <div className="flex items-center gap-3">
          <div className="w-10 h-10 rounded-xl bg-red-100 flex items-center justify-center">
            <AlertTriangle className="w-5 h-5 text-red-600" />
          </div>
          <div>
            <h1 className="text-xl font-bold text-gray-900">Privacy Incident & Breach Workflow</h1>
            <p className="text-sm text-gray-600">GDPR Article 33-34 / DPDP Section 8(6) — Breach notification management</p>
          </div>
        </div>
        <button
          onClick={() => setShowForm(!showForm)}
          className="flex items-center gap-2 px-3 py-2 text-sm font-medium text-white bg-ocean-600 rounded-lg hover:bg-ocean-700"
        >
          <Plus className="w-4 h-4" />
          Log Incident
        </button>
      </div>

      {/* Stats */}
      <div className="grid grid-cols-2 sm:grid-cols-4 gap-3 mb-6">
        <div className="bg-white rounded-xl border border-gray-100 p-4">
          <div className="flex items-center gap-2 mb-1">
            <Clock className="w-4 h-4 text-slate-500" />
            <span className="text-xs text-gray-500">Open</span>
          </div>
          <p className="text-2xl font-bold text-gray-900">{stats.open}</p>
        </div>
        <div className="bg-white rounded-xl border border-gray-100 p-4">
          <div className="flex items-center gap-2 mb-1">
            <AlertTriangle className="w-4 h-4 text-blue-500" />
            <span className="text-xs text-gray-500">Investigating</span>
          </div>
          <p className="text-2xl font-bold text-gray-900">{stats.investigating}</p>
        </div>
        <div className="bg-white rounded-xl border border-gray-100 p-4">
          <div className="flex items-center gap-2 mb-1">
            <CheckCircle className="w-4 h-4 text-green-500" />
            <span className="text-xs text-gray-500">Resolved</span>
          </div>
          <p className="text-2xl font-bold text-gray-900">{stats.resolved}</p>
        </div>
        <div className="bg-white rounded-xl border border-gray-100 p-4">
          <div className="flex items-center gap-2 mb-1">
            <Users className="w-4 h-4 text-red-500" />
            <span className="text-xs text-gray-500">Affected Users</span>
          </div>
          <p className="text-2xl font-bold text-gray-900">{stats.affected}</p>
        </div>
      </div>

      {/* New Incident Form */}
      {showForm && (
        <div className="bg-white rounded-2xl border border-gray-200 p-5 mb-6 space-y-4">
          <h2 className="text-lg font-bold text-gray-900">Log New Privacy Incident</h2>
          <div className="grid grid-cols-1 sm:grid-cols-2 gap-4">
            <div>
              <label className="block text-sm font-medium text-gray-700 mb-1">Incident Type</label>
              <select
                value={formData.incidentType}
                onChange={(e) => setFormData({ ...formData, incidentType: e.target.value })}
                className="w-full px-3 py-2 text-sm border border-gray-300 rounded-lg focus:ring-2 focus:ring-ocean-500"
              >
                {INCIDENT_TYPES.map((t) => (
                  <option key={t} value={t}>{t.replace(/_/g, ' ')}</option>
                ))}
              </select>
            </div>
            <div>
              <label className="block text-sm font-medium text-gray-700 mb-1">Severity</label>
              <select
                value={formData.severity}
                onChange={(e) => setFormData({ ...formData, severity: e.target.value })}
                className="w-full px-3 py-2 text-sm border border-gray-300 rounded-lg focus:ring-2 focus:ring-ocean-500"
              >
                <option value="low">Low</option>
                <option value="medium">Medium</option>
                <option value="high">High</option>
                <option value="critical">Critical</option>
              </select>
            </div>
          </div>
          <div>
            <label className="block text-sm font-medium text-gray-700 mb-1">Summary *</label>
            <input
              type="text"
              value={formData.summary}
              onChange={(e) => setFormData({ ...formData, summary: e.target.value })}
              placeholder="Brief summary of the incident..."
              className="w-full px-3 py-2 text-sm border border-gray-300 rounded-lg focus:ring-2 focus:ring-ocean-500"
            />
          </div>
          <div>
            <label className="block text-sm font-medium text-gray-700 mb-1">Details</label>
            <textarea
              value={formData.details}
              onChange={(e) => setFormData({ ...formData, details: e.target.value })}
              rows={4}
              placeholder="Detailed description, timeline, root cause, mitigation steps..."
              className="w-full px-3 py-2 text-sm border border-gray-300 rounded-lg focus:ring-2 focus:ring-ocean-500"
            />
          </div>
          <div>
            <label className="block text-sm font-medium text-gray-700 mb-1">Affected Users Count</label>
            <input
              type="number"
              value={formData.affectedUsersCount}
              onChange={(e) => setFormData({ ...formData, affectedUsersCount: e.target.value })}
              placeholder="0"
              className="w-full px-3 py-2 text-sm border border-gray-300 rounded-lg focus:ring-2 focus:ring-ocean-500"
            />
          </div>
          <div className="flex gap-3">
            <button
              onClick={handleCreate}
              disabled={loading}
              className="px-4 py-2 text-sm font-medium text-white bg-ocean-600 rounded-lg hover:bg-ocean-700 disabled:opacity-50"
            >
              {loading ? 'Logging...' : 'Log Incident'}
            </button>
            <button
              onClick={() => setShowForm(false)}
              className="px-4 py-2 text-sm font-medium text-gray-700 bg-white border border-gray-300 rounded-lg hover:bg-gray-50"
            >
              Cancel
            </button>
          </div>
        </div>
      )}

      {/* Incidents List */}
      {incidents.length === 0 ? (
        <div className="text-center py-12 bg-white rounded-2xl border border-gray-100">
          <Shield className="w-10 h-10 text-gray-300 mx-auto mb-3" />
          <p className="text-gray-500">No privacy incidents recorded.</p>
        </div>
      ) : (
        <div className="space-y-3">
          {incidents.map((incident) => (
            <div key={incident.id} className="bg-white rounded-2xl border border-gray-100 p-4">
              <div className="flex items-start justify-between mb-2">
                <div className="flex-1">
                  <div className="flex items-center gap-2 mb-1">
                    <span className={`px-2 py-0.5 text-xs font-medium rounded-full border ${SEVERITY_COLORS[incident.severity] || SEVERITY_COLORS.medium}`}>
                      {incident.severity}
                    </span>
                    <span className="text-xs text-gray-500 capitalize">{incident.incident_type?.replace(/_/g, ' ')}</span>
                  </div>
                  <p className="text-sm font-semibold text-gray-900">{incident.summary}</p>
                  {incident.details && (
                    <p className="text-xs text-gray-600 mt-1">{incident.details}</p>
                  )}
                  <div className="flex items-center gap-4 mt-2 text-xs text-gray-500">
                    <span>{new Date(incident.created_at).toLocaleString()}</span>
                    {incident.affected_users_count > 0 && (
                      <span className="flex items-center gap-1">
                        <Users className="w-3 h-3" />
                        {incident.affected_users_count} affected
                      </span>
                    )}
                  </div>
                </div>
                <div className="flex items-center gap-2">
                  {STATUS_ICONS[incident.status]}
                  <select
                    value={incident.status}
                    onChange={(e) => handleStatusChange(incident.id, e.target.value)}
                    className="text-xs px-2 py-1 border border-gray-300 rounded-lg focus:ring-2 focus:ring-ocean-500"
                  >
                    <option value="open">Open</option>
                    <option value="investigating">Investigating</option>
                    <option value="contained">Contained</option>
                    <option value="resolved">Resolved</option>
                    <option value="closed">Closed</option>
                  </select>
                </div>
              </div>
              {incident.resolved_at && (
                <p className="text-xs text-green-600 mt-2">
                  Resolved on {new Date(incident.resolved_at).toLocaleString()}
                </p>
              )}
            </div>
          ))}
        </div>
      )}

      {/* GDPR/DPDP Notice */}
      <div className="mt-6 rounded-xl bg-slate-50 border border-slate-100 p-4">
        <p className="text-sm text-slate-800">
          <strong>GDPR Article 33:</strong> Notify the supervisory authority within 72 hours of becoming aware of a breach.
          <strong> DPDP Section 8(6):</strong> Notify the Data Protection Board and affected individuals promptly.
        </p>
      </div>
    </div>
  );
}
