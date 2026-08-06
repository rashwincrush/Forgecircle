/**
 * TenantAccessRequestsPage.jsx
 *
 * Page shown to tenant admins (institute_owner, institute_admin, admin) where
 * they can see the queue of pending access requests from platform_support
 * agents, approve/deny them, and revoke active access in real-time.
 *
 * Real-time: Subscribes to postgres_changes on tenant_access_requests
 * filtered by tenant_id, so new requests appear instantly without refresh.
 *
 * Route: /support/access-requests
 * Permission: tenant.members.manage (tenant admin)
 *
 * Phase 4 — Consent flow frontend.
 */

import React, { useState, useEffect, useCallback } from 'react';
import { useAuth } from '../../contexts/AuthContext';
import { LifebuoyIcon, BellAlertIcon } from '@heroicons/react/24/outline';
import toast from 'react-hot-toast';
import {
  getMyTenantAccessRequests,
  subscribeToTenantAccessRequests,
} from '../../api/tenantAccess';
import TenantAccessApprovalCard from './TenantAccessApprovalCard';
import logger from '../../utils/logger';

const STATUS_FILTERS = [
  { value: 'pending', label: 'Pending' },
  { value: 'approved', label: 'Active' },
  { value: 'denied', label: 'Denied' },
  { value: 'revoked', label: 'Revoked' },
  { value: 'expired', label: 'Expired' },
  { value: null, label: 'All' },
];

export default function TenantAccessRequestsPage() {
  const { profile } = useAuth();
  const [requests, setRequests] = useState([]);
  const [loading, setLoading] = useState(true);
  const [statusFilter, setStatusFilter] = useState('pending');

  const fetchRequests = useCallback(async () => {
    setLoading(true);
    try {
      const data = await getMyTenantAccessRequests({ status: statusFilter, limit: 50 });
      setRequests(data);
    } catch (err) {
      logger.error('Failed to fetch access requests:', err);
      toast.error('Failed to load access requests');
    } finally {
      setLoading(false);
    }
  }, [statusFilter]);

  // Initial fetch + refetch on filter change
  useEffect(() => {
    fetchRequests();
  }, [fetchRequests]);

  // Real-time subscription
  useEffect(() => {
    if (!profile?.tenant_id) return;
    const unsubscribe = subscribeToTenantAccessRequests({
      tenantId: profile.tenant_id,
      onChange: (payload) => {
        logger.info('Real-time access request change:', payload.eventType);
        // Refetch on any change (insert/update/delete)
        fetchRequests();
        // Show toast for new pending requests
        if (payload.eventType === 'INSERT' && payload.new?.status === 'pending') {
          toast.success('New access request received', { icon: '🔔' });
        }
      },
    });
    return unsubscribe;
  }, [profile?.tenant_id, fetchRequests]);

  const handleAction = useCallback((actionType, requestId) => {
    // The real-time subscription will refetch, but we can also optimistically update
    setRequests((prev) =>
      prev.map((r) =>
        r.id === requestId
          ? {
              ...r,
              status: actionType,
              decided_at: new Date().toISOString(),
              approver_name: profile?.first_name + ' ' + profile?.last_name,
            }
          : r
      )
    );
  }, [profile]);

  const pendingCount = requests.filter((r) => r.status === 'pending').length;

  return (
    <div className="max-w-4xl mx-auto p-6">
      {/* Header */}
      <div className="mb-6">
        <div className="flex items-center gap-3 mb-2">
          <div className="flex-shrink-0 h-10 w-10 rounded-lg bg-blue-600 flex items-center justify-center">
            <LifebuoyIcon className="h-6 w-6 text-white" />
          </div>
          <div>
            <h1 className="text-2xl font-bold text-gray-900">Access Requests</h1>
            <p className="text-sm text-gray-800">
              Platform Support agents requesting access to your tenant
            </p>
          </div>
        </div>
        {pendingCount > 0 && (
          <div className="inline-flex items-center gap-2 px-3 py-1.5 rounded-full bg-slate-100 border border-slate-200 text-slate-800 text-sm font-medium">
            <BellAlertIcon className="h-4 w-4" />
            {pendingCount} pending {pendingCount === 1 ? 'request' : 'requests'}
          </div>
        )}
      </div>

      {/* Status filter tabs */}
      <div className="flex gap-1 mb-6 border-b border-gray-200">
        {STATUS_FILTERS.map((filter) => (
          <button
            key={filter.label}
            onClick={() => setStatusFilter(filter.value)}
            className={`px-4 py-2 text-sm font-medium border-b-2 transition-colors ${
              statusFilter === filter.value
                ? 'border-blue-600 text-blue-600'
                : 'border-transparent text-gray-800 hover:text-gray-800'
            }`}
          >
            {filter.label}
          </button>
        ))}
      </div>

      {/* Content */}
      {loading ? (
        <div className="text-center py-12">
          <div className="text-gray-400 text-sm">Loading requests...</div>
        </div>
      ) : requests.length === 0 ? (
        <div className="text-center py-12">
          <LifebuoyIcon className="h-12 w-12 text-gray-300 mx-auto mb-3" />
          <p className="text-gray-800 text-sm">
            {statusFilter === 'pending'
              ? 'No pending access requests. You will be notified when a support agent requests access.'
              : `No ${statusFilter} access requests.`}
          </p>
        </div>
      ) : (
        <div className="space-y-4">
          {requests.map((request) => (
            <TenantAccessApprovalCard
              key={request.id}
              request={request}
              onAction={handleAction}
            />
          ))}
        </div>
      )}
    </div>
  );
}
