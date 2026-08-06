import React, { useState, useEffect, useCallback } from 'react';
import { useNotification } from '../../hooks/useNotification';
import { fetchPendingJobs } from '../../services/jobService';
import { supabase } from '../../utils/supabase';
import logger from '../../utils/logger';
import {
  CheckIcon,
  XMarkIcon,
  LinkIcon,
  UserIcon,
  EnvelopeIcon,
  PhoneIcon,
  ClockIcon,
} from '@heroicons/react/24/outline';

const AdminApprovalQueue = () => {
  const { showSuccess, showError } = useNotification();
  const [jobs, setJobs] = useState([]);
  const [loading, setLoading] = useState(true);
  const [total, setTotal] = useState(0);
  const [rejectingId, setRejectingId] = useState(null);
  const [rejectReason, setRejectReason] = useState('');
  const [processing, setProcessing] = useState({});

  const loadPending = useCallback(async () => {
    setLoading(true);
    const result = await fetchPendingJobs(50, 0);
    if (result.error) {
      showError(result.error);
    } else {
      setJobs(result.data);
      setTotal(result.total);
    }
    setLoading(false);
  }, [showError]);

  useEffect(() => {
    loadPending();
  }, [loadPending]);

  const handleApprove = async (jobId) => {
    setProcessing({ ...processing, [jobId]: 'approving' });
    try {
      const { error } = await supabase.rpc('admin_set_job_approval', {
        p_job_id: jobId,
        p_approved: true,
        p_rejected: false,
      });
      if (error) throw error;
      showSuccess('Job approved and is now live.');
      setJobs(jobs.filter((j) => j.id !== jobId));
      setTotal((prev) => prev - 1);
    } catch (err) {
      logger.error('Approve error:', err);
      showError(err.message || 'Failed to approve job.');
    } finally {
      setProcessing((prev) => {
        const next = { ...prev };
        delete next[jobId];
        return next;
      });
    }
  };

  const handleReject = async (jobId) => {
    setProcessing({ ...processing, [jobId]: 'rejecting' });
    try {
      const { error } = await supabase.rpc('admin_set_job_approval', {
        p_job_id: jobId,
        p_approved: false,
        p_rejected: true,
        p_reason: rejectReason.trim() || null,
      });
      if (error) throw error;
      showSuccess('Job rejected.');
      setJobs(jobs.filter((j) => j.id !== jobId));
      setTotal((prev) => prev - 1);
      setRejectingId(null);
      setRejectReason('');
    } catch (err) {
      logger.error('Reject error:', err);
      showError(err.message || 'Failed to reject job.');
    } finally {
      setProcessing((prev) => {
        const next = { ...prev };
        delete next[jobId];
        return next;
      });
    }
  };

  if (loading) {
    return (
      <div className="flex items-center justify-center py-20">
        <div className="animate-spin rounded-full h-8 w-8 border-b-2 border-ocean-600" />
      </div>
    );
  }

  if (jobs.length === 0) {
    return (
      <div className="text-center py-20">
        <CheckIcon className="h-12 w-12 text-green-500 mx-auto mb-3" />
        <h3 className="text-lg font-semibold text-gray-900">All caught up!</h3>
        <p className="text-gray-500 text-sm mt-1">No jobs pending approval.</p>
      </div>
    );
  }

  return (
    <div className="max-w-3xl mx-auto px-4 py-6">
      <div className="mb-6">
        <h1 className="text-2xl font-bold text-gray-900">Pending Approval</h1>
        <p className="text-gray-500 text-sm mt-1">
          {total} job{total !== 1 ? 's' : ''} waiting for your review.
        </p>
      </div>

      <div className="space-y-4">
        {jobs.map((job) => (
          <div key={job.id} className="bg-white rounded-xl shadow-sm border border-gray-200 p-5">
            {/* Header */}
            <div className="flex items-start justify-between mb-3">
              <div>
                <h3 className="text-lg font-semibold text-gray-900">{job.title}</h3>
                {job.company_name && (
                  <p className="text-sm text-gray-600">{job.company_name}</p>
                )}
              </div>
              <span className="inline-flex items-center gap-1 text-xs text-amber-700 bg-amber-50 px-2 py-1 rounded-full">
                <ClockIcon className="h-3 w-3" /> Pending
              </span>
            </div>

            {/* Audience */}
            {job.allow_students !== undefined && (
              <div className="flex items-center gap-2 text-xs mb-3">
                <span className={`inline-flex items-center gap-1 px-2 py-0.5 rounded-full font-medium ${job.allow_students ? 'bg-green-50 text-green-700' : 'bg-gray-100 text-gray-600'}`}>
                  {job.allow_students ? 'Students allowed' : 'Alumni only'}
                </span>
              </div>
            )}

            {/* Poster info */}
            <div className="flex items-center gap-2 text-xs text-gray-500 mb-3">
              <UserIcon className="h-4 w-4" />
              <span>
                Posted by <strong className="text-gray-700">{job.posted_by_name || 'Unknown'}</strong>
                {job.posted_by_batch_year && ` (${job.posted_by_batch_year})`}
              </span>
            </div>

            {/* Description */}
            {job.description && (
              <p className="text-sm text-gray-700 bg-gray-50 rounded-lg p-3 mb-3 line-clamp-4">
                {job.description}
              </p>
            )}

            {/* Link */}
            {job.application_url && (
              <a
                href={job.application_url}
                target="_blank"
                rel="noopener noreferrer"
                className="flex items-center gap-1 text-sm text-ocean-600 hover:text-ocean-700 mb-3"
              >
                <LinkIcon className="h-4 w-4" />
                {job.application_url.length > 50
                  ? job.application_url.substring(0, 50) + '...'
                  : job.application_url}
              </a>
            )}

            {/* Contact */}
            {(job.contact_name || job.contact_email || job.contact_phone) && (
              <div className="flex flex-wrap gap-3 text-xs text-gray-600 mb-4">
                {job.contact_name && <span className="flex items-center gap-1"><UserIcon className="h-3 w-3" /> {job.contact_name}</span>}
                {job.contact_email && <span className="flex items-center gap-1"><EnvelopeIcon className="h-3 w-3" /> {job.contact_email}</span>}
                {job.contact_phone && <span className="flex items-center gap-1"><PhoneIcon className="h-3 w-3" /> {job.contact_phone}</span>}
              </div>
            )}

            {/* Actions */}
            {rejectingId === job.id ? (
              <div className="flex flex-col gap-2">
                <input
                  type="text"
                  value={rejectReason}
                  onChange={(e) => setRejectReason(e.target.value)}
                  placeholder="Reason for rejection (optional)"
                  className="w-full px-3 py-2 border border-gray-300 rounded-lg text-sm focus:ring-2 focus:ring-red-500"
                  autoFocus
                />
                <div className="flex gap-2">
                  <button
                    onClick={() => handleReject(job.id)}
                    disabled={processing[job.id]}
                    className="px-4 py-2 bg-red-600 text-white rounded-lg text-sm font-medium hover:bg-red-700 disabled:opacity-50"
                  >
                    {processing[job.id] === 'rejecting' ? 'Rejecting...' : 'Confirm Reject'}
                  </button>
                  <button
                    onClick={() => { setRejectingId(null); setRejectReason(''); }}
                    className="px-4 py-2 border border-gray-300 text-gray-700 rounded-lg text-sm font-medium hover:bg-gray-50"
                  >
                    Cancel
                  </button>
                </div>
              </div>
            ) : (
              <div className="flex gap-2">
                <button
                  onClick={() => handleApprove(job.id)}
                  disabled={processing[job.id]}
                  className="flex items-center gap-1 px-4 py-2 bg-green-600 text-white rounded-lg text-sm font-medium hover:bg-green-700 disabled:opacity-50"
                >
                  <CheckIcon className="h-4 w-4" />
                  {processing[job.id] === 'approving' ? 'Approving...' : 'Approve'}
                </button>
                <button
                  onClick={() => setRejectingId(job.id)}
                  disabled={processing[job.id]}
                  className="flex items-center gap-1 px-4 py-2 border border-red-300 text-red-700 rounded-lg text-sm font-medium hover:bg-red-50 disabled:opacity-50"
                >
                  <XMarkIcon className="h-4 w-4" />
                  Reject
                </button>
              </div>
            )}
          </div>
        ))}
      </div>
    </div>
  );
};

export default AdminApprovalQueue;
