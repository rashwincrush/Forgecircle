/**
 * SupportViewAsPage.jsx
 *
 * Landing page for platform_support agents. Shows:
 *   - "Request Access" button (opens TenantAccessRequestModal)
 *   - List of the agent's own access requests (all statuses)
 *   - Active access banner with countdown timer + "Start View-As" button
 *
 * Real-time: Subscribes to postgres_changes on tenant_access_requests
 * filtered by requester_id, so approvals/denials/revocations appear instantly.
 *
 * Route: /admin/support/view-as
 * Permission: platform.impersonation.start
 *
 * Phase 4 — Consent flow frontend.
 * Phase 5 will wire the "Start View-As" button to the ViewAsRoleContext.
 * Phase 6 will gate the start_impersonation RPC on active access.
 *
 * IMPORTANT: This page is for platform_support role only. It does NOT
 * use AdminGate (which would block non-admin users). It uses ProtectedRoute
 * with platform.impersonation.start permission directly.
 */

import React, { useState, useEffect, useCallback } from 'react';
import { useAuth } from '../../contexts/AuthContext';
import { useViewAsRole } from '../../contexts/ViewAsRoleContext';
import {
  LifebuoyIcon,
  EyeIcon,
  PlusIcon,
  CheckCircleIcon,
  XCircleIcon,
  ArrowPathIcon,
  ClockIcon,
  StopIcon,
} from '@heroicons/react/24/outline';
import toast from 'react-hot-toast';
import {
  getMyAccessRequests,
  subscribeToMyAccessRequests,
} from '../../api/tenantAccess';
import TenantAccessRequestModal from './TenantAccessRequestModal';
import logger from '../../utils/logger';

const STATUS_META = {
  pending: { icon: ClockIcon, color: 'text-slate-600', bg: 'bg-slate-50', border: 'border-slate-200', label: 'Pending' },
  approved: { icon: CheckCircleIcon, color: 'text-green-600', bg: 'bg-green-50', border: 'border-green-200', label: 'Approved' },
  denied: { icon: XCircleIcon, color: 'text-red-600', bg: 'bg-red-50', border: 'border-red-200', label: 'Denied' },
  revoked: { icon: ArrowPathIcon, color: 'text-gray-600', bg: 'bg-gray-50', border: 'border-gray-200', label: 'Revoked' },
  expired: { icon: ClockIcon, color: 'text-gray-500', bg: 'bg-gray-50', border: 'border-gray-200', label: 'Expired' },
};

function formatTimeRemaining(expiresAt) {
  if (!expiresAt) return '';
  const remaining = new Date(expiresAt).getTime() - Date.now();
  if (remaining <= 0) return 'expired';
  const mins = Math.floor(remaining / 60000);
  const secs = Math.floor((remaining % 60000) / 1000);
  return `${mins}m ${secs}s`;
}

export default function SupportViewAsPage() {
  const { user } = useAuth();
  const { tenantViewAs, isTenantViewAsMode, startTenantViewAs, exitTenantViewAs } = useViewAsRole();
  const [requests, setRequests] = useState([]);
  const [loading, setLoading] = useState(true);
  const [modalOpen, setModalOpen] = useState(false);
  const [now, setNow] = useState(Date.now());

  const fetchRequests = useCallback(async () => {
    setLoading(true);
    try {
      const data = await getMyAccessRequests({ limit: 50 });
      setRequests(data);
    } catch (err) {
      logger.error('Failed to fetch my access requests:', err);
      toast.error('Failed to load your access requests');
    } finally {
      setLoading(false);
    }
  }, []);

  // Initial fetch
  useEffect(() => {
    fetchRequests();
  }, [fetchRequests]);

  // Real-time subscription for the current user's requests
  useEffect(() => {
    if (!user?.id) return;
    const unsubscribe = subscribeToMyAccessRequests({
      requesterId: user.id,
      onChange: (payload) => {
        logger.info('Real-time my access request change:', payload.eventType);
        fetchRequests();
        // Toast notifications for state changes
        if (payload.eventType === 'UPDATE' && payload.new?.status !== payload.old?.status) {
          const newStatus = payload.new?.status;
          if (newStatus === 'approved') {
            toast.success('Access approved! You can now start view-as.');
          } else if (newStatus === 'denied') {
            toast.error('Access request denied by tenant admin.');
          } else if (newStatus === 'revoked') {
            toast.error('Your access has been revoked by the tenant admin.');
          } else if (newStatus === 'expired') {
            toast('Access expired.', { icon: '⏰' });
          }
        }
      },
    });
    return unsubscribe;
  }, [user?.id, fetchRequests]);

  // Tick every second for countdown timers
  useEffect(() => {
    const hasActive = requests.some(
      (r) => r.status === 'approved' && r.access_expires_at && new Date(r.access_expires_at) > new Date()
    );
    if (!hasActive) return;
    const interval = setInterval(() => setNow(Date.now()), 1000);
    return () => clearInterval(interval);
  }, [requests]);

  // Find the active (approved, not expired) request
  const activeRequest = requests.find(
    (r) => r.status === 'approved' && r.access_expires_at && new Date(r.access_expires_at).getTime() > now
  );

  const handleRequestSubmitted = useCallback(() => {
    fetchRequests();
  }, [fetchRequests]);

  return (
    <div className="max-w-4xl mx-auto p-6">
      {/* Header */}
      <div className="mb-6">
        <div className="flex items-center gap-3 mb-2">
          <div className="flex-shrink-0 h-10 w-10 rounded-lg bg-blue-600 flex items-center justify-center">
            <LifebuoyIcon className="h-6 w-6 text-white" />
          </div>
          <div>
            <h1 className="text-2xl font-bold text-gray-900">Institution View-As</h1>
            <p className="text-sm text-gray-500">
              Request consent-based access to reproduce institution issues
            </p>
          </div>
        </div>
      </div>

      {/* Active access banner */}
      {activeRequest && !isTenantViewAsMode && (
        <div className="mb-6 rounded-xl bg-green-50 border border-green-300 p-4">
          <div className="flex items-center justify-between">
            <div className="flex items-center gap-3">
              <CheckCircleIcon className="h-6 w-6 text-green-600" />
              <div>
                <p className="text-sm font-semibold text-green-900">
                  Active access to {activeRequest.tenant_name}
                </p>
                <p className="text-xs text-green-700">
                  Expires in {formatTimeRemaining(activeRequest.access_expires_at)}
                </p>
              </div>
            </div>
            <button
              className="inline-flex items-center gap-2 px-4 py-2 rounded-lg bg-green-600 text-white text-sm font-medium hover:bg-green-700 transition-colors"
              onClick={() => {
                startTenantViewAs({
                  requestId: activeRequest.id,
                  tenantId: activeRequest.tenant_id,
                  tenantName: activeRequest.tenant_name,
                  role: activeRequest.requested_role || 'admin',
                  expiresAt: activeRequest.access_expires_at,
                });
                toast.success('Institution view-as started. You are now viewing as ' + (activeRequest.requested_role || 'admin') + ' in ' + activeRequest.tenant_name);
              }}
            >
              <EyeIcon className="h-4 w-4" />
              Start View-As
            </button>
          </div>
        </div>
      )}

      {/* Active view-as session banner */}
      {isTenantViewAsMode && tenantViewAs && (
        <div className="mb-6 rounded-xl bg-blue-50 border border-blue-300 p-4">
          <div className="flex items-center justify-between">
            <div className="flex items-center gap-3">
              <EyeIcon className="h-6 w-6 text-blue-600" />
              <div>
                <p className="text-sm font-semibold text-blue-900">
                  Viewing {tenantViewAs.tenantName} as {tenantViewAs.role}
                </p>
                <p className="text-xs text-blue-700">
                  Expires in {formatTimeRemaining(tenantViewAs.expiresAt)} · Read-only · No data export
                </p>
              </div>
            </div>
            <button
              className="inline-flex items-center gap-2 px-4 py-2 rounded-lg bg-red-600 text-white text-sm font-medium hover:bg-red-700 transition-colors"
              onClick={() => {
                exitTenantViewAs();
                toast.success('Institution view-as exited');
              }}
            >
              <StopIcon className="h-4 w-4" />
              Exit View-As
            </button>
          </div>
        </div>
      )}

      {/* Request access button */}
      <div className="mb-6">
        <button
          onClick={() => setModalOpen(true)}
          className="inline-flex items-center gap-2 px-4 py-2.5 rounded-lg bg-blue-600 text-white text-sm font-medium hover:bg-blue-700 transition-colors shadow-sm"
        >
          <PlusIcon className="h-5 w-5" />
          Request Tenant Access
        </button>
      </div>

      {/* Request history */}
      <div>
        <h2 className="text-lg font-semibold text-gray-900 mb-3">Your Access Requests</h2>
        {loading ? (
          <div className="space-y-3 animate-pulse" role="status" aria-live="polite">
            <div className="h-20 bg-gray-200 rounded-xl w-full" />
            <div className="h-20 bg-gray-200 rounded-xl w-full" />
            <div className="h-20 bg-gray-200 rounded-xl w-full" />
          </div>
        ) : requests.length === 0 ? (
          <div className="text-center py-12 rounded-xl border border-gray-200 bg-gray-50">
            <LifebuoyIcon className="h-12 w-12 text-gray-300 mx-auto mb-3" />
            <p className="text-gray-500 text-sm">
              No access requests yet. Click "Request Tenant Access" to get started.
            </p>
          </div>
        ) : (
          <div className="space-y-3">
            {requests.map((req) => {
              const meta = STATUS_META[req.status] || STATUS_META.pending;
              const StatusIcon = meta.icon;
              const isActive = req.status === 'approved' && req.access_expires_at && new Date(req.access_expires_at).getTime() > now;
              return (
                <div key={req.id} className={`rounded-xl border ${meta.border} ${meta.bg} p-4`}>
                  <div className="flex items-start justify-between">
                    <div className="flex-1">
                      <div className="flex items-center gap-2 mb-1">
                        <span className="text-sm font-semibold text-gray-900">{req.tenant_name || 'Unknown Institution'}</span>
                        <span className={`inline-flex items-center gap-1 px-2 py-0.5 rounded-full text-xs font-medium ${meta.bg} ${meta.color} border ${meta.border}`}>
                          <StatusIcon className="h-3 w-3" />
                          {meta.label}
                        </span>
                      </div>
                      <p className="text-sm text-gray-600 mb-1">{req.reason}</p>
                      {req.requested_role && (
                        <p className="text-xs text-gray-500">
                          View-As: <span className="capitalize">{req.requested_role.replace(/_/g, ' ')}</span>
                        </p>
                      )}
                      {req.denial_reason && (
                        <p className="text-xs text-red-600 mt-1">Denied: {req.denial_reason}</p>
                      )}
                      {isActive && (
                        <p className="text-xs text-green-700 mt-1 font-medium">
                          ⏱ {formatTimeRemaining(req.access_expires_at)} remaining
                        </p>
                      )}
                      <p className="text-xs text-gray-400 mt-1">
                        Requested {new Date(req.requested_at).toLocaleString()}
                      </p>
                    </div>
                  </div>
                </div>
              );
            })}
          </div>
        )}
      </div>

      {/* Request modal */}
      <TenantAccessRequestModal
        isOpen={modalOpen}
        onClose={() => setModalOpen(false)}
        onSubmitted={handleRequestSubmitted}
      />
    </div>
  );
}
