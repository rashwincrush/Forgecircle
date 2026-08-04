/**
 * TenantAccessApprovalCard.jsx
 *
 * Card component shown to tenant admins for each access request.
 * Supports three actions:
 *   - Approve (with duration selector: 30/60/90/120 min)
 *   - Deny (with optional denial reason)
 *   - Revoke (only for already-approved/active requests)
 *
 * Real-time: The parent page subscribes to postgres_changes and
 * passes updated request data via props, so this card always
 * reflects the current state.
 *
 * Phase 4 — Consent flow frontend.
 */

import React, { useState } from 'react';
import PropTypes from 'prop-types';
import {
  CheckCircleIcon,
  XCircleIcon,
  ArrowPathIcon,
  ClockIcon,
  ShieldCheckIcon,
} from '@heroicons/react/24/outline';
import toast from 'react-hot-toast';
import {
  approveTenantAccess,
  denyTenantAccess,
  revokeTenantAccess,
} from '../../api/tenantAccess';
import logger from '../../utils/logger';

const STATUS_STYLES = {
  pending: { bg: 'bg-slate-50', border: 'border-slate-200', text: 'text-slate-700', label: 'Pending', icon: ClockIcon },
  approved: { bg: 'bg-green-50', border: 'border-green-200', text: 'text-green-700', label: 'Approved', icon: CheckCircleIcon },
  denied: { bg: 'bg-red-50', border: 'border-red-200', text: 'text-red-700', label: 'Denied', icon: XCircleIcon },
  revoked: { bg: 'bg-gray-50', border: 'border-gray-200', text: 'text-gray-600', label: 'Revoked', icon: ArrowPathIcon },
  expired: { bg: 'bg-gray-50', border: 'border-gray-200', text: 'text-gray-500', label: 'Expired', icon: ClockIcon },
};

const DURATION_OPTIONS = [
  { value: 30, label: '30 min' },
  { value: 60, label: '60 min' },
  { value: 90, label: '90 min' },
  { value: 120, label: '2 hr' },
];

function formatTimeAgo(dateStr) {
  if (!dateStr) return '';
  const diff = Date.now() - new Date(dateStr).getTime();
  const mins = Math.floor(diff / 60000);
  if (mins < 1) return 'just now';
  if (mins < 60) return `${mins}m ago`;
  const hrs = Math.floor(mins / 60);
  if (hrs < 24) return `${hrs}h ago`;
  return `${Math.floor(hrs / 24)}d ago`;
}

function formatExpiry(dateStr) {
  if (!dateStr) return '';
  const remaining = new Date(dateStr).getTime() - Date.now();
  if (remaining <= 0) return 'expired';
  const mins = Math.floor(remaining / 60000);
  const secs = Math.floor((remaining % 60000) / 1000);
  return `${mins}m ${secs}s remaining`;
}

const TenantAccessApprovalCard = ({ request, onAction }) => {
  const [action, setAction] = useState(null); // 'approve' | 'deny' | 'revoke' | null
  const [duration, setDuration] = useState(60);
  const [denialReason, setDenialReason] = useState('');
  const [submitting, setSubmitting] = useState(false);

  const status = STATUS_STYLES[request.status] || STATUS_STYLES.pending;
  const StatusIcon = status.icon;
  const isPending = request.status === 'pending';
  const isActive = request.status === 'approved' && request.access_expires_at && new Date(request.access_expires_at) > new Date();

  const handleApprove = async () => {
    setSubmitting(true);
    try {
      const result = await approveTenantAccess({ requestId: request.id, durationMinutes: duration });
      if (result.success) {
        toast.success(`Access approved for ${duration} minutes`);
        setAction(null);
        if (onAction) onAction('approved', request.id);
      } else {
        toast.error(result.error || 'Failed to approve');
      }
    } catch (err) {
      logger.error('Approve access error:', err);
      toast.error('An unexpected error occurred');
    } finally {
      setSubmitting(false);
    }
  };

  const handleDeny = async () => {
    setSubmitting(true);
    try {
      const result = await denyTenantAccess({ requestId: request.id, denialReason: denialReason.trim() || null });
      if (result.success) {
        toast.success('Access request denied');
        setAction(null);
        if (onAction) onAction('denied', request.id);
      } else {
        toast.error(result.error || 'Failed to deny');
      }
    } catch (err) {
      logger.error('Deny access error:', err);
      toast.error('An unexpected error occurred');
    } finally {
      setSubmitting(false);
    }
  };

  const handleRevoke = async () => {
    setSubmitting(true);
    try {
      const result = await revokeTenantAccess({ requestId: request.id });
      if (result.success) {
        toast.success('Access revoked. Impersonation session ended.');
        setAction(null);
        if (onAction) onAction('revoked', request.id);
      } else {
        toast.error(result.error || 'Failed to revoke');
      }
    } catch (err) {
      logger.error('Revoke access error:', err);
      toast.error('An unexpected error occurred');
    } finally {
      setSubmitting(false);
    }
  };

  return (
    <div className={`rounded-xl border ${status.border} ${status.bg} p-4 shadow-sm`}>
      {/* Header: requester + status */}
      <div className="flex items-start justify-between mb-3">
        <div className="flex items-center gap-3">
          <div className="flex-shrink-0 h-10 w-10 rounded-full bg-blue-600 flex items-center justify-center text-white text-sm font-semibold">
            {(request.requester_name || '?').charAt(0).toUpperCase()}
          </div>
          <div>
            <p className="text-sm font-semibold text-gray-900">{request.requester_name || 'Unknown Agent'}</p>
            <p className="text-xs text-gray-500">Platform Support · {formatTimeAgo(request.requested_at)}</p>
          </div>
        </div>
        <div className={`inline-flex items-center gap-1 px-2.5 py-1 rounded-full text-xs font-medium ${status.bg} ${status.text} border ${status.border}`}>
          <StatusIcon className="h-3.5 w-3.5" />
          {status.label}
        </div>
      </div>

      {/* Reason */}
      <div className="mb-3">
        <p className="text-xs font-medium text-gray-500 uppercase tracking-wide mb-1">Reason</p>
        <p className="text-sm text-gray-700">{request.reason}</p>
      </div>

      {/* Requested role (if specified) */}
      {request.requested_role && (
        <div className="mb-3">
          <p className="text-xs font-medium text-gray-500 uppercase tracking-wide mb-1">Requested View-As Role</p>
          <p className="text-sm text-gray-700 capitalize">{request.requested_role.replace(/_/g, ' ')}</p>
        </div>
      )}

      {/* Active access info */}
      {isActive && (
        <div className="mb-3 rounded-lg bg-green-100 border border-green-300 p-2.5">
          <div className="flex items-center gap-2 text-sm text-green-800">
            <ShieldCheckIcon className="h-4 w-4" />
            <span className="font-medium">Active access</span>
            <span className="text-green-600 text-xs">· {formatExpiry(request.access_expires_at)}</span>
          </div>
        </div>
      )}

      {/* Denial reason (if denied) */}
      {request.status === 'denied' && request.denial_reason && (
        <div className="mb-3">
          <p className="text-xs font-medium text-gray-500 uppercase tracking-wide mb-1">Denial Reason</p>
          <p className="text-sm text-gray-600">{request.denial_reason}</p>
        </div>
      )}

      {/* Approver info (if decided) */}
      {request.approver_name && request.status !== 'pending' && (
        <div className="mb-3 text-xs text-gray-500">
          {request.status === 'denied' ? 'Denied' : 'Approved'} by {request.approver_name}
          {request.decided_at && ` · ${formatTimeAgo(request.decided_at)}`}
        </div>
      )}

      {/* Action buttons for pending requests */}
      {isPending && !action && (
        <div className="flex gap-2 pt-2">
          <button
            onClick={() => setAction('approve')}
            className="flex-1 inline-flex items-center justify-center gap-1.5 px-3 py-2 rounded-lg bg-green-600 text-white text-sm font-medium hover:bg-green-700 transition-colors"
          >
            <CheckCircleIcon className="h-4 w-4" />
            Approve
          </button>
          <button
            onClick={() => setAction('deny')}
            className="flex-1 inline-flex items-center justify-center gap-1.5 px-3 py-2 rounded-lg bg-white border border-red-300 text-red-700 text-sm font-medium hover:bg-red-50 transition-colors"
          >
            <XCircleIcon className="h-4 w-4" />
            Deny
          </button>
        </div>
      )}

      {/* Revoke button for active requests */}
      {isActive && !action && (
        <div className="pt-2">
          <button
            onClick={() => setAction('revoke')}
            className="w-full inline-flex items-center justify-center gap-1.5 px-3 py-2 rounded-lg bg-red-600 text-white text-sm font-medium hover:bg-red-700 transition-colors"
          >
            <ArrowPathIcon className="h-4 w-4" />
            Revoke Access Now
          </button>
        </div>
      )}

      {/* Approve form */}
      {action === 'approve' && (
        <div className="pt-2 space-y-3">
          <div>
            <label className="block text-xs font-medium text-gray-600 mb-1">Duration</label>
            <div className="flex gap-2">
              {DURATION_OPTIONS.map((opt) => (
                <button
                  key={opt.value}
                  onClick={() => setDuration(opt.value)}
                  className={`px-3 py-1.5 rounded-lg text-xs font-medium transition-colors ${
                    duration === opt.value
                      ? 'bg-green-600 text-white'
                      : 'bg-white border border-gray-300 text-gray-700 hover:bg-gray-50'
                  }`}
                >
                  {opt.label}
                </button>
              ))}
            </div>
          </div>
          <div className="flex gap-2">
            <button
              onClick={() => setAction(null)}
              className="flex-1 px-3 py-2 rounded-lg bg-gray-100 text-gray-700 text-sm font-medium hover:bg-gray-200 transition-colors"
            >
              Cancel
            </button>
            <button
              onClick={handleApprove}
              disabled={submitting}
              className="flex-1 px-3 py-2 rounded-lg bg-green-600 text-white text-sm font-medium hover:bg-green-700 transition-colors disabled:opacity-50"
            >
              {submitting ? 'Approving...' : 'Confirm Approval'}
            </button>
          </div>
        </div>
      )}

      {/* Deny form */}
      {action === 'deny' && (
        <div className="pt-2 space-y-3">
          <div>
            <label className="block text-xs font-medium text-gray-600 mb-1">
              Denial Reason <span className="text-gray-400">(optional)</span>
            </label>
            <textarea
              rows={2}
              value={denialReason}
              onChange={(e) => setDenialReason(e.target.value)}
              placeholder="Reason for denial..."
              className="w-full px-3 py-2 border border-gray-300 rounded-lg focus:outline-none focus:ring-2 focus:ring-red-500 text-sm"
            />
          </div>
          <div className="flex gap-2">
            <button
              onClick={() => setAction(null)}
              className="flex-1 px-3 py-2 rounded-lg bg-gray-100 text-gray-700 text-sm font-medium hover:bg-gray-200 transition-colors"
            >
              Cancel
            </button>
            <button
              onClick={handleDeny}
              disabled={submitting}
              className="flex-1 px-3 py-2 rounded-lg bg-red-600 text-white text-sm font-medium hover:bg-red-700 transition-colors disabled:opacity-50"
            >
              {submitting ? 'Denying...' : 'Confirm Denial'}
            </button>
          </div>
        </div>
      )}

      {/* Revoke confirmation */}
      {action === 'revoke' && (
        <div className="pt-2 space-y-3">
          <p className="text-sm text-red-700">
            Are you sure? This will immediately end the support agent's access and
            terminate any active impersonation session.
          </p>
          <div className="flex gap-2">
            <button
              onClick={() => setAction(null)}
              className="flex-1 px-3 py-2 rounded-lg bg-gray-100 text-gray-700 text-sm font-medium hover:bg-gray-200 transition-colors"
            >
              Cancel
            </button>
            <button
              onClick={handleRevoke}
              disabled={submitting}
              className="flex-1 px-3 py-2 rounded-lg bg-red-600 text-white text-sm font-medium hover:bg-red-700 transition-colors disabled:opacity-50"
            >
              {submitting ? 'Revoking...' : 'Revoke Now'}
            </button>
          </div>
        </div>
      )}
    </div>
  );
};

TenantAccessApprovalCard.propTypes = {
  request: PropTypes.shape({
    id: PropTypes.string.isRequired,
    requester_name: PropTypes.string,
    requester_id: PropTypes.string,
    reason: PropTypes.string.isRequired,
    requested_role: PropTypes.string,
    status: PropTypes.string.isRequired,
    requested_at: PropTypes.string,
    decided_at: PropTypes.string,
    access_started_at: PropTypes.string,
    access_expires_at: PropTypes.string,
    revoked_at: PropTypes.string,
    approver_name: PropTypes.string,
    denial_reason: PropTypes.string,
  }).isRequired,
  onAction: PropTypes.func,
};

export default TenantAccessApprovalCard;
