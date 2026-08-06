/**
 * TenantAccessRequestModal.jsx
 *
 * Modal used by platform_support agents to request consent-based access
 * to a tenant's data. The agent selects a tenant, provides a reason,
 * and optionally specifies which role they want to view-as.
 *
 * On submit, calls request_tenant_access RPC which notifies all tenant
 * admins (institute_owner, institute_admin, admin) via in-app notification.
 *
 * Phase 4 — Consent flow frontend.
 */

import React, { useState, useEffect, useMemo } from 'react';
import PropTypes from 'prop-types';
import { Dialog, Transition } from '@headlessui/react';
import { XMarkIcon, LifebuoyIcon } from '@heroicons/react/24/outline';
import toast from 'react-hot-toast';
import { requestTenantAccess } from '../../api/tenantAccess';
import { supabase } from '../../utils/supabase';
import logger from '../../utils/logger';

const DURATION_OPTIONS = [
  { value: 30, label: '30 minutes' },
  { value: 60, label: '60 minutes (default)' },
  { value: 90, label: '90 minutes' },
  { value: 120, label: '2 hours (max)' },
];

const TenantAccessRequestModal = ({ isOpen, onClose, onSubmitted }) => {
  const [tenants, setTenants] = useState([]);
  const [tenantsLoading, setTenantsLoading] = useState(false);
  const [selectedTenantId, setSelectedTenantId] = useState('');
  const [reason, setReason] = useState('');
  const [requestedRole, setRequestedRole] = useState('');
  const [durationMinutes, setDurationMinutes] = useState(60);
  const [submitting, setSubmitting] = useState(false);

  // Fetch tenant list when modal opens
  useEffect(() => {
    if (!isOpen) return;
    let cancelled = false;
    async function fetchTenants() {
      setTenantsLoading(true);
      try {
        const { data, error } = await supabase
          .from('tenants')
          .select('id, name')
          .eq('is_active', true)
          .order('name');
        if (error) throw error;
        if (!cancelled) setTenants(data || []);
      } catch (err) {
        logger.error('Failed to fetch tenants for access request:', err);
        if (!cancelled) toast.error('Failed to load tenant list');
      } finally {
        if (!cancelled) setTenantsLoading(false);
      }
    }
    fetchTenants();
    return () => { cancelled = true; };
  }, [isOpen]);

  // Reset form when modal closes
  useEffect(() => {
    if (!isOpen) {
      setSelectedTenantId('');
      setReason('');
      setRequestedRole('');
      setDurationMinutes(60);
    }
  }, [isOpen]);

  const canSubmit = useMemo(
    () => selectedTenantId && reason.trim().length >= 10 && !submitting,
    [selectedTenantId, reason, submitting]
  );

  const handleSubmit = async () => {
    if (!canSubmit) return;
    setSubmitting(true);
    try {
      const result = await requestTenantAccess({
        tenantId: selectedTenantId,
        reason: reason.trim(),
        requestedRole: requestedRole || null,
        metadata: { requestedDurationMinutes: durationMinutes },
      });
      if (result.success) {
        toast.success('Access request submitted. Tenant admins have been notified.');
        if (onSubmitted) onSubmitted(result.requestId);
        onClose();
      } else {
        toast.error(result.error || 'Failed to submit access request');
      }
    } catch (err) {
      logger.error('TenantAccessRequestModal submit error:', err);
      toast.error('An unexpected error occurred');
    } finally {
      setSubmitting(false);
    }
  };

  return (
    <Transition appear show={isOpen} as={React.Fragment}>
      <Dialog as="div" className="relative z-30" onClose={onClose}>
        <Transition.Child as={React.Fragment} enter="ease-out duration-300" enterFrom="opacity-0" enterTo="opacity-100" leave="ease-in duration-200" leaveFrom="opacity-100" leaveTo="opacity-0">
          <div className="fixed inset-0 bg-black bg-opacity-30" />
        </Transition.Child>
        <div className="fixed inset-0 overflow-y-auto">
          <div className="flex min-h-full items-center justify-center p-4 text-center">
            <Transition.Child as={React.Fragment} enter="ease-out duration-300" enterFrom="opacity-0 scale-95" enterTo="opacity-100 scale-100" leave="ease-in duration-200" leaveFrom="opacity-100 scale-100" leaveTo="opacity-0 scale-95">
              <Dialog.Panel className="w-full max-w-lg transform overflow-hidden rounded-2xl bg-white p-6 text-left align-middle shadow-xl transition-all">
                <Dialog.Title as="h3" className="text-lg font-semibold leading-6 text-gray-900 flex justify-between items-center">
                  <span className="flex items-center gap-2">
                    <LifebuoyIcon className="h-5 w-5 text-blue-600" />
                    Request Tenant Access
                  </span>
                  <button onClick={onClose} aria-label="Close" className="text-gray-400 hover:text-gray-600">
                    <XMarkIcon className="h-6 w-6" />
                  </button>
                </Dialog.Title>

                <div className="mt-4 space-y-4">
                  <p className="text-sm text-gray-500">
                    Submit a consent-based access request. The tenant's admins will be notified
                    and must approve before you can view-as their data.
                  </p>

                  {/* Tenant selector */}
                  <div>
                    <label className="block text-sm font-medium text-gray-700 mb-1">
                      Tenant <span className="text-red-500">*</span>
                    </label>
                    {tenantsLoading ? (
                      <div className="text-sm text-gray-400 py-2">Loading tenants...</div>
                    ) : (
                      <select
                        value={selectedTenantId}
                        onChange={(e) => setSelectedTenantId(e.target.value)}
                        className="w-full px-3 py-2 border border-gray-300 rounded-lg focus:outline-none focus:ring-2 focus:ring-blue-500 text-sm"
                      >
                        <option value="">Select a tenant...</option>
                        {tenants.map((t) => (
                          <option key={t.id} value={t.id}>{t.name}</option>
                        ))}
                      </select>
                    )}
                  </div>

                  {/* Requested role (optional) */}
                  <div>
                    <label className="block text-sm font-medium text-gray-700 mb-1">
                      View-As Role <span className="text-gray-400 text-xs">(optional)</span>
                    </label>
                    <select
                      value={requestedRole}
                      onChange={(e) => setRequestedRole(e.target.value)}
                      className="w-full px-3 py-2 border border-gray-300 rounded-lg focus:outline-none focus:ring-2 focus:ring-blue-500 text-sm"
                    >
                      <option value="">Default tenant role</option>
                      <option value="admin">Admin</option>
                      <option value="institute_owner">Institute Owner</option>
                      <option value="placement_officer">Placement Officer</option>
                      <option value="student">Student</option>
                      <option value="alumni">Alumni</option>
                      <option value="employer">Employer</option>
                    </select>
                  </div>

                  {/* Reason */}
                  <div>
                    <label className="block text-sm font-medium text-gray-700 mb-1">
                      Reason <span className="text-red-500">*</span>
                      <span className="text-gray-400 text-xs ml-1">(min 10 characters)</span>
                    </label>
                    <textarea
                      rows={3}
                      value={reason}
                      onChange={(e) => setReason(e.target.value)}
                      placeholder="Describe why you need access to this tenant's data (e.g. reproducing ticket #1234)..."
                      className="w-full px-3 py-2 border border-gray-300 rounded-lg focus:outline-none focus:ring-2 focus:ring-blue-500 text-sm"
                    />
                    <div className="text-xs text-gray-400 mt-1">{reason.trim().length} characters</div>
                  </div>

                  {/* Duration selector */}
                  <div>
                    <label className="block text-sm font-medium text-gray-700 mb-1">
                      Requested Duration
                    </label>
                    <div className="flex gap-2">
                      {DURATION_OPTIONS.map((opt) => (
                        <button
                          key={opt.value}
                          type="button"
                          onClick={() => setDurationMinutes(opt.value)}
                          className={`px-3 py-1.5 rounded-lg text-xs font-medium transition-colors ${
                            durationMinutes === opt.value
                              ? 'bg-blue-600 text-white'
                              : 'bg-white border border-gray-300 text-gray-700 hover:bg-gray-50'
                          }`}
                        >
                          {opt.label}
                        </button>
                      ))}
                    </div>
                  </div>

                  {/* Info banner */}
                  <div className="rounded-lg bg-blue-50 border border-blue-200 p-3">
                    <p className="text-xs text-blue-700">
                      <strong>Note:</strong> Access is read-only. You cannot download, upload,
                      export, or import any data. The tenant admin can revoke access at any time.
                    </p>
                  </div>
                </div>

                {/* Actions */}
                <div className="mt-6 flex justify-end space-x-3">
                  <button
                    type="button"
                    className="inline-flex justify-center rounded-md border border-gray-300 bg-white px-4 py-2 text-sm font-medium text-gray-700 shadow-sm hover:bg-gray-50"
                    onClick={onClose}
                  >
                    Cancel
                  </button>
                  <button
                    type="button"
                    className="inline-flex items-center justify-center min-h-[44px] px-4 rounded-lg bg-gradient-to-b from-blue-500 to-blue-600 text-white text-sm font-medium hover:from-blue-600 hover:to-blue-700 transition-colors duration-200 focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-blue-500 focus-visible:ring-offset-2 disabled:opacity-50 disabled:cursor-not-allowed"
                    onClick={handleSubmit}
                    disabled={!canSubmit}
                  >
                    {submitting ? 'Submitting...' : 'Submit Request'}
                  </button>
                </div>
              </Dialog.Panel>
            </Transition.Child>
          </div>
        </div>
      </Dialog>
    </Transition>
  );
};

TenantAccessRequestModal.propTypes = {
  isOpen: PropTypes.bool.isRequired,
  onClose: PropTypes.func.isRequired,
  onSubmitted: PropTypes.func,
};

export default TenantAccessRequestModal;
