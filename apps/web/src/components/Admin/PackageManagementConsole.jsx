/**
 * PackageManagementConsole — Super admin console for managing sellable packages,
 * their feature mappings, and tenant entitlements.
 *
 * FADOS V4 — Phase 6: Admin UI Enhancement
 *
 * Features:
 * - View all packages with their feature mappings
 * - View tenant entitlements
 * - View effective entitled features for current tenant
 * - Assign/revoke tenant entitlements (Phase 6)
 * - Add/remove feature mappings for packages (Phase 6)
 *
 * Access: super_admin only (guarded by route + component-level check)
 */

import React, { useState, useEffect, useCallback } from 'react';
import {
  ExclamationTriangleIcon,
  CheckCircleIcon,
  XCircleIcon,
  ChevronDownIcon,
  ChevronRightIcon,
  CubeIcon,
  TicketIcon,
  SparklesIcon,
  PlusIcon,
  TrashIcon,
  XMarkIcon,
} from '@heroicons/react/24/outline';
import { usePermissions } from '../../hooks/usePermissions';
import {
  getPackages,
  getTenantEntitlements,
  getTenantSeatPools,
  getEntitledFeatures,
  assignTenantEntitlement,
  revokeTenantEntitlement,
  updatePackageFeatureMapping,
  removePackageFeatureMapping,
} from '../../utils/supabase';
import { mockPackages, mockTenantEntitlements, mockEntitledFeatures } from './previewMockData';
import logger from '../../utils/logger';
import { toFriendlyToast } from '../../utils/errors';
import toast from 'react-hot-toast';

const STATUS_COLORS = {
  active: 'bg-green-100 text-green-800',
  suspended: 'bg-yellow-100 text-yellow-800',
  expired: 'bg-gray-100 text-gray-800',
  pending: 'bg-blue-100 text-blue-800',
  cancelled: 'bg-red-100 text-red-800',
};

const TIER_COLORS = {
  0: 'bg-gray-100 text-gray-800',
  1: 'bg-blue-100 text-blue-800',
  2: 'bg-purple-100 text-purple-800',
  10: 'bg-indigo-100 text-indigo-800',
  11: 'bg-indigo-100 text-indigo-800',
};

function formatPrice(cents, isCustom) {
  if (isCustom) return 'Custom';
  if (cents === 0) return 'Free';
  return `$${(cents / 100).toFixed(2)}`;
}

export default function PackageManagementConsole({ preview = false }) {
  const { isSuperAdmin: isSuperAdminUser } = usePermissions();
  const isSuperAdmin = preview || isSuperAdminUser;

  const [packages, setPackages] = useState([]);
  const [entitlements, setEntitlements] = useState([]);
  const [seatPools, setSeatPools] = useState([]);
  const [entitledFeatures, setEntitledFeatures] = useState(null);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState(null);
  const [expandedPackage, setExpandedPackage] = useState(null);
  const [activeTab, setActiveTab] = useState('packages');
  const [showAssignModal, setShowAssignModal] = useState(false);
  const [assignForm, setAssignForm] = useState({ tenantId: '', packageKey: '', billingCycle: 'monthly', isAddon: false });
  const [saving, setSaving] = useState(false);

  const fetchData = useCallback(async () => {
    if (!isSuperAdmin) return;
    setLoading(true);
    setError(null);
    try {
      if (preview) {
        setPackages(mockPackages);
        setEntitlements(mockTenantEntitlements);
        setEntitledFeatures(mockEntitledFeatures);
        return;
      }
      const [pkgResult, entResult, poolResult, featResult] = await Promise.all([
        getPackages(),
        getTenantEntitlements(),
        getTenantSeatPools(),
        getEntitledFeatures(),
      ]);
      if (pkgResult.error) throw pkgResult.error;
      if (entResult.error) throw entResult.error;
      if (poolResult.error) throw poolResult.error;
      if (featResult.error) throw featResult.error;
      setPackages(pkgResult.data || []);
      setEntitlements(entResult.data || []);
      setSeatPools(poolResult.data || []);
      setEntitledFeatures(featResult.data || {});
    } catch (err) {
      logger.error('Error fetching package data:', err);
      setError(err.message || 'Failed to load package data');
      toFriendlyToast(toast, err, 'Could not load package data. Please try again.');
    } finally {
      setLoading(false);
    }
  }, [isSuperAdmin, preview]);

  useEffect(() => {
    if (isSuperAdmin) {
      fetchData();
    }
  }, [fetchData, isSuperAdmin]);

  const handleAssignEntitlement = useCallback(async () => {
    if (!assignForm.tenantId || !assignForm.packageKey) {
      toast.error('Tenant ID and package are required');
      return;
    }
    if (preview) {
      toast('Preview mode — write actions are disabled');
      return;
    }
    setSaving(true);
    try {
      const { error } = await assignTenantEntitlement(
        assignForm.tenantId,
        assignForm.packageKey,
        assignForm.billingCycle,
        assignForm.isAddon
      );
      if (error) throw error;
      toast.success('Entitlement assigned successfully');
      setShowAssignModal(false);
      setAssignForm({ tenantId: '', packageKey: '', billingCycle: 'monthly', isAddon: false });
      fetchData();
    } catch (err) {
      logger.error('Error assigning entitlement:', err);
      toFriendlyToast(toast, err, 'Could not assign entitlement.');
    } finally {
      setSaving(false);
    }
  }, [assignForm, fetchData, preview]);

  const handleRevokeEntitlement = useCallback(async (entitlementId) => {
    if (!window.confirm('Revoke this entitlement? This will cancel it immediately.')) return;
    if (preview) {
      toast('Preview mode — write actions are disabled');
      return;
    }
    try {
      const { error } = await revokeTenantEntitlement(entitlementId);
      if (error) throw error;
      toast.success('Entitlement revoked');
      fetchData();
    } catch (err) {
      logger.error('Error revoking entitlement:', err);
      toFriendlyToast(toast, err, 'Could not revoke entitlement.');
    }
  }, [fetchData, preview]);

  const handleAddFeature = useCallback(async (packageKey, featureKey, isAddon) => {
    if (preview) {
      toast('Preview mode — write actions are disabled');
      return;
    }
    try {
      const { error } = await updatePackageFeatureMapping(packageKey, featureKey, true, isAddon);
      if (error) throw error;
      toast.success(`Feature "${featureKey}" added to ${packageKey}`);
      fetchData();
    } catch (err) {
      logger.error('Error adding feature mapping:', err);
      toFriendlyToast(toast, err, 'Could not add feature mapping.');
    }
  }, [fetchData, preview]);

  const handleRemoveFeature = useCallback(async (packageKey, featureKey) => {
    if (!window.confirm(`Remove feature "${featureKey}" from ${packageKey}?`)) return;
    if (preview) {
      toast('Preview mode — write actions are disabled');
      return;
    }
    try {
      const { error } = await removePackageFeatureMapping(packageKey, featureKey);
      if (error) throw error;
      toast.success(`Feature "${featureKey}" removed from ${packageKey}`);
      fetchData();
    } catch (err) {
      logger.error('Error removing feature mapping:', err);
      toFriendlyToast(toast, err, 'Could not remove feature mapping.');
    }
  }, [fetchData, preview]);

  if (!isSuperAdmin) {
    return (
      <div className="bg-red-100 border-l-4 border-red-500 text-red-700 p-6 rounded-md shadow-md mx-auto max-w-2xl my-10">
        <div className="flex items-center">
          <ExclamationTriangleIcon className="h-8 w-8 mr-3" />
          <div>
            <h3 className="text-xl font-semibold">Access Denied</h3>
            <p className="mt-1">This console is restricted to Super Administrators only.</p>
          </div>
        </div>
      </div>
    );
  }

  if (loading) {
    return (
      <div className="flex items-center justify-center min-h-[400px]">
        <div className="animate-spin rounded-full h-12 w-12 border-b-2 border-blue-600"></div>
        <p className="ml-4 text-gray-600">Loading package data...</p>
      </div>
    );
  }

  if (error) {
    return (
      <div className="bg-red-50 border-l-4 border-red-500 p-6 rounded-md shadow-md mx-auto max-w-3xl my-10">
        <h3 className="text-lg font-semibold text-red-800">Error Loading Package Data</h3>
        <p className="mt-2 text-sm text-red-700">{error}</p>
        <div className="mt-4 bg-red-100 rounded p-3 text-xs text-red-800">
          <p className="font-semibold">Troubleshooting:</p>
          <ul className="list-disc list-inside mt-1 space-y-1">
            <li>Verify the Phase 2 migration has been applied</li>
            <li>Run <code className="bg-red-200 px-1 rounded">SELECT * FROM public.packages</code> to check seed data</li>
            <li>Check that <code className="bg-red-200 px-1 rounded">get_entitled_features()</code> RPC exists</li>
          </ul>
        </div>
      </div>
    );
  }

  return (
    <div className="max-w-7xl mx-auto p-6 space-y-6">
        {/* Header */}
        <div className="flex items-center justify-between">
          <div>
            <h1 className="text-2xl font-bold text-gray-900 flex items-center gap-2">
              <CubeIcon className="h-7 w-7 text-blue-600" />
              Package Management Console
            </h1>
            <p className="text-sm text-gray-500 mt-1">
              Manage sellable packages, feature mappings, and tenant entitlements
            </p>
          </div>
        </div>

        {/* Tabs */}
        <div className="border-b border-gray-200">
          <nav className="-mb-px flex space-x-8">
            <button
              onClick={() => setActiveTab('packages')}
              className={`py-2 px-1 border-b-2 font-medium text-sm ${
                activeTab === 'packages'
                  ? 'border-blue-500 text-blue-600'
                  : 'border-transparent text-gray-500 hover:text-gray-700 hover:border-gray-300'
              }`}
            >
              Packages ({packages.length})
            </button>
            <button
              onClick={() => setActiveTab('entitlements')}
              className={`py-2 px-1 border-b-2 font-medium text-sm ${
                activeTab === 'entitlements'
                  ? 'border-blue-500 text-blue-600'
                  : 'border-transparent text-gray-500 hover:text-gray-700 hover:border-gray-300'
              }`}
            >
              Tenant Entitlements ({entitlements.length})
            </button>
            <button
              onClick={() => setActiveTab('effective')}
              className={`py-2 px-1 border-b-2 font-medium text-sm ${
                activeTab === 'effective'
                  ? 'border-blue-500 text-blue-600'
                  : 'border-transparent text-gray-500 hover:text-gray-700 hover:border-gray-300'
              }`}
            >
              Effective Features ({entitledFeatures ? Object.keys(entitledFeatures).length : 0})
            </button>
            <button
              onClick={() => setActiveTab('seats')}
              className={`py-2 px-1 border-b-2 font-medium text-sm ${
                activeTab === 'seats'
                  ? 'border-blue-500 text-blue-600'
                  : 'border-transparent text-gray-500 hover:text-gray-700 hover:border-gray-300'
              }`}
            >
              Seat Usage ({seatPools.length})
            </button>
          </nav>
        </div>

        {/* Packages Tab */}
        {activeTab === 'packages' && (
          <div className="space-y-4">
            {packages.length === 0 ? (
              <div className="text-center py-12 bg-gray-50 rounded-lg">
                <CubeIcon className="h-12 w-12 text-gray-400 mx-auto" />
                <p className="mt-2 text-gray-500">No packages found.</p>
              </div>
            ) : (
              packages.map((pkg) => (
                <div key={pkg.id} className="bg-white rounded-lg shadow-sm border border-gray-200 overflow-hidden">
                  <div
                    className="px-4 py-3 cursor-pointer hover:bg-gray-50 transition-colors"
                    onClick={() => setExpandedPackage(expandedPackage === pkg.id ? null : pkg.id)}
                  >
                    <div className="flex items-center justify-between">
                      <div className="flex items-center gap-3">
                        {expandedPackage === pkg.id ? (
                          <ChevronDownIcon className="h-5 w-5 text-gray-400" />
                        ) : (
                          <ChevronRightIcon className="h-5 w-5 text-gray-400" />
                        )}
                        <div>
                          <h3 className="text-lg font-semibold text-gray-900">{pkg.display_name}</h3>
                          <p className="text-xs text-gray-500">{pkg.package_key}</p>
                        </div>
                        <span className={`px-2 py-0.5 rounded text-xs font-medium ${TIER_COLORS[pkg.tier_order] || 'bg-gray-100 text-gray-800'}`}>
                          Tier {pkg.tier_order}
                        </span>
                        {pkg.is_custom && (
                          <span className="px-2 py-0.5 rounded text-xs font-medium bg-purple-100 text-purple-800">
                            Custom
                          </span>
                        )}
                      </div>
                      <div className="text-right">
                        <p className="text-lg font-semibold text-gray-900">
                          {formatPrice(pkg.price_monthly_cents, pkg.is_custom)}
                          {!pkg.is_custom && pkg.price_monthly_cents > 0 && (
                            <span className="text-sm font-normal text-gray-500">/mo</span>
                          )}
                        </p>
                        <p className="text-xs text-gray-500">
                          {pkg.price_annual_cents > 0
                            ? `${formatPrice(pkg.price_annual_cents, false)}/yr`
                            : ''}
                        </p>
                      </div>
                    </div>
                    {pkg.description && (
                      <p className="mt-2 text-sm text-gray-600">{pkg.description}</p>
                    )}
                  </div>

                  {expandedPackage === pkg.id && (
                    <div className="border-t border-gray-200 px-4 py-3 bg-gray-50">
                      <h4 className="text-xs font-semibold text-gray-500 uppercase mb-2">
                        Included Features ({pkg.package_features?.length || 0})
                      </h4>
                      {pkg.package_features && pkg.package_features.length > 0 ? (
                        <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-3 gap-2">
                          {pkg.package_features.map((pf) => (
                            <div
                              key={pf.feature_key}
                              className="flex items-center gap-2 bg-white rounded px-3 py-2 border border-gray-200"
                            >
                              {pf.is_included ? (
                                <CheckCircleIcon className="h-4 w-4 text-green-500 flex-shrink-0" />
                              ) : (
                                <XCircleIcon className="h-4 w-4 text-red-400 flex-shrink-0" />
                              )}
                              <span className="text-sm text-gray-700">{pf.feature_key}</span>
                              {pf.is_addon && (
                                <span className="text-xs px-1.5 py-0.5 bg-indigo-100 text-indigo-700 rounded">
                                  Add-on
                                </span>
                              )}
                              <button
                                onClick={(e) => {
                                  e.stopPropagation();
                                  handleRemoveFeature(pkg.package_key, pf.feature_key);
                                }}
                                className="ml-auto text-red-500 hover:text-red-700"
                                title="Remove feature"
                              >
                                <TrashIcon className="h-3.5 w-3.5" />
                              </button>
                            </div>
                          ))}
                        </div>
                      ) : (
                        <p className="text-sm text-gray-500">No features mapped to this package yet.</p>
                      )}

                      {/* Add Feature dropdown */}
                      <div className="mt-3 flex items-center gap-2" onClick={(e) => e.stopPropagation()}>
                        <select
                          id={`add-feature-${pkg.id}`}
                          defaultValue=""
                          onChange={(e) => {
                            e.stopPropagation();
                            if (e.target.value) {
                              handleAddFeature(pkg.package_key, e.target.value, pkg.tier_order >= 10);
                              e.target.value = '';
                            }
                          }}
                          className="px-2 py-1 border border-gray-300 rounded-md text-xs"
                        >
                          <option value="">+ Add feature...</option>
                          {['directory_enabled', 'jobs_enabled', 'mentorship_enabled', 'messaging_enabled', 'notifications_enabled']
                            .filter((f) => !pkg.package_features?.some((pf) => pf.feature_key === f))
                            .map((f) => (
                              <option key={f} value={f}>{f}</option>
                            ))}
                        </select>
                      </div>

                      {pkg.metadata && Object.keys(pkg.metadata).length > 0 && (
                        <div className="mt-4">
                          <h4 className="text-xs font-semibold text-gray-500 uppercase mb-2">Metadata</h4>
                          <pre className="text-xs bg-white rounded p-2 border border-gray-200 overflow-x-auto">
                            {JSON.stringify(pkg.metadata, null, 2)}
                          </pre>
                        </div>
                      )}
                    </div>
                  )}
                </div>
              ))
            )}
          </div>
        )}

        {/* Entitlements Tab */}
        {activeTab === 'entitlements' && (
          <div className="space-y-4">
            <div className="flex justify-end">
              <button
                onClick={() => setShowAssignModal(true)}
                className="inline-flex items-center gap-1.5 px-3 py-1.5 bg-blue-600 text-white rounded-md text-sm font-medium hover:bg-blue-700 transition-colors"
              >
                <PlusIcon className="h-4 w-4" />
                Assign Entitlement
              </button>
            </div>
            {entitlements.length === 0 ? (
              <div className="text-center py-12 bg-gray-50 rounded-lg">
                <TicketIcon className="h-12 w-12 text-gray-400 mx-auto" />
                <p className="mt-2 text-gray-500">No tenant entitlements found.</p>
              </div>
            ) : (
              <div className="bg-white rounded-lg shadow-sm border border-gray-200 overflow-hidden">
                <table className="min-w-full divide-y divide-gray-200">
                  <thead className="bg-gray-50">
                    <tr>
                      <th className="px-4 py-3 text-left text-xs font-semibold text-gray-500 uppercase">Tenant</th>
                      <th className="px-4 py-3 text-left text-xs font-semibold text-gray-500 uppercase">Package</th>
                      <th className="px-4 py-3 text-left text-xs font-semibold text-gray-500 uppercase">Status</th>
                      <th className="px-4 py-3 text-left text-xs font-semibold text-gray-500 uppercase">Billing</th>
                      <th className="px-4 py-3 text-left text-xs font-semibold text-gray-500 uppercase">Add-on</th>
                      <th className="px-4 py-3 text-left text-xs font-semibold text-gray-500 uppercase">Period</th>
                      <th className="px-4 py-3 text-left text-xs font-semibold text-gray-500 uppercase">Actions</th>
                    </tr>
                  </thead>
                  <tbody className="divide-y divide-gray-200">
                    {entitlements.map((ent) => (
                      <tr key={ent.id} className="hover:bg-gray-50">
                        <td className="px-4 py-3 text-sm text-gray-900 font-mono">
                          {ent.tenant_id?.substring(0, 8)}...
                        </td>
                        <td className="px-4 py-3 text-sm text-gray-900">
                          {ent.packages?.display_name || 'Unknown'}
                          <span className="block text-xs text-gray-500">{ent.packages?.package_key}</span>
                        </td>
                        <td className="px-4 py-3">
                          <span className={`px-2 py-0.5 rounded text-xs font-medium ${STATUS_COLORS[ent.status] || 'bg-gray-100 text-gray-800'}`}>
                            {ent.status}
                          </span>
                        </td>
                        <td className="px-4 py-3 text-sm text-gray-700">{ent.billing_cycle}</td>
                        <td className="px-4 py-3 text-sm text-gray-700">
                          {ent.is_addon ? (
                            <span className="text-indigo-600 font-medium">Yes</span>
                          ) : (
                            <span className="text-gray-400">No</span>
                          )}
                        </td>
                        <td className="px-4 py-3 text-xs text-gray-500">
                          {ent.current_period_start && (
                            <div>From: {new Date(ent.current_period_start).toLocaleDateString()}</div>
                          )}
                          {ent.current_period_end && (
                            <div>To: {new Date(ent.current_period_end).toLocaleDateString()}</div>
                          )}
                        </td>
                        <td className="px-4 py-3">
                          {ent.status === 'active' && (
                            <button
                              onClick={() => handleRevokeEntitlement(ent.id)}
                              className="inline-flex items-center gap-1 text-xs text-red-600 hover:text-red-800 font-medium"
                            >
                              <TrashIcon className="h-3.5 w-3.5" />
                              Revoke
                            </button>
                          )}
                        </td>
                      </tr>
                    ))}
                  </tbody>
                </table>
              </div>
            )}
          </div>
        )}

        {/* Effective Features Tab */}
        {activeTab === 'effective' && (
          <div className="space-y-4">
            <div className="bg-blue-50 border border-blue-200 rounded-lg p-4">
              <div className="flex items-start gap-3">
                <SparklesIcon className="h-5 w-5 text-blue-600 flex-shrink-0 mt-0.5" />
                <div>
                  <h3 className="text-sm font-semibold text-blue-900">Effective Entitled Features</h3>
                  <p className="text-xs text-blue-700 mt-1">
                    These are the features the current tenant is entitled to, computed by merging
                    package features with tenant-specific overrides. This is the output of the
                    <code className="bg-blue-100 px-1 rounded mx-1">get_entitled_features()</code>
                    RPC.
                  </p>
                </div>
              </div>
            </div>

            {entitledFeatures && Object.keys(entitledFeatures).length > 0 ? (
              <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-3 gap-2">
                {Object.entries(entitledFeatures)
                  .sort(([a], [b]) => a.localeCompare(b))
                  .map(([key, enabled]) => (
                    <div
                      key={key}
                      className="flex items-center gap-2 bg-white rounded px-3 py-2 border border-gray-200"
                    >
                      {enabled ? (
                        <CheckCircleIcon className="h-4 w-4 text-green-500 flex-shrink-0" />
                      ) : (
                        <XCircleIcon className="h-4 w-4 text-red-400 flex-shrink-0" />
                      )}
                      <span className="text-sm text-gray-700 font-mono">{key}</span>
                      <span className={`ml-auto text-xs font-medium ${enabled ? 'text-green-600' : 'text-red-500'}`}>
                        {enabled ? 'Enabled' : 'Disabled'}
                      </span>
                    </div>
                  ))}
              </div>
            ) : (
              <div className="text-center py-12 bg-gray-50 rounded-lg">
                <SparklesIcon className="h-12 w-12 text-gray-400 mx-auto" />
                <p className="mt-2 text-gray-500">No entitled features found for current tenant.</p>
              </div>
            )}
          </div>
        )}

        {/* Seat Usage Tab */}
        {activeTab === 'seats' && (
          <div className="space-y-4">
            <div className="bg-blue-50 border border-blue-200 rounded-lg p-4">
              <div className="flex items-start gap-3">
                <TicketIcon className="h-5 w-5 text-blue-600 flex-shrink-0 mt-0.5" />
                <div>
                  <h3 className="text-sm font-semibold text-blue-900">Billable Seat Usage</h3>
                  <p className="text-xs text-blue-700 mt-1">
                    Seats are calculated from approved alumni and student members only.
                    Governance roles, employers, and pending users are not counted.
                  </p>
                </div>
              </div>
            </div>

            {seatPools.length === 0 ? (
              <div className="text-center py-12 bg-gray-50 rounded-lg">
                <TicketIcon className="h-12 w-12 text-gray-400 mx-auto" />
                <p className="mt-2 text-gray-500">No seat-pool data found.</p>
              </div>
            ) : (
              <div className="bg-white rounded-lg shadow-sm border border-gray-200 overflow-hidden">
                <table className="min-w-full divide-y divide-gray-200">
                  <thead className="bg-gray-50">
                    <tr>
                      <th className="px-4 py-3 text-left text-xs font-medium text-gray-500 uppercase tracking-wider">Tenant</th>
                      <th className="px-4 py-3 text-left text-xs font-medium text-gray-500 uppercase tracking-wider">Package</th>
                      <th className="px-4 py-3 text-right text-xs font-medium text-gray-500 uppercase tracking-wider">Seats Used</th>
                      <th className="px-4 py-3 text-right text-xs font-medium text-gray-500 uppercase tracking-wider">Limit</th>
                      <th className="px-4 py-3 text-center text-xs font-medium text-gray-500 uppercase tracking-wider">Status</th>
                    </tr>
                  </thead>
                  <tbody className="bg-white divide-y divide-gray-200">
                    {seatPools.map((pool) => (
                      <tr key={pool.id}>
                        <td className="px-4 py-3 text-sm text-gray-900">{pool.tenants?.name || pool.tenant_id}</td>
                        <td className="px-4 py-3 text-sm text-gray-700">{pool.packages?.display_name || pool.package_id}</td>
                        <td className="px-4 py-3 text-sm text-right font-medium text-gray-900">{pool.seats_used}</td>
                        <td className="px-4 py-3 text-sm text-right text-gray-600">{pool.seats_limit}</td>
                        <td className="px-4 py-3 text-center text-xs">
                          <span className={`inline-flex items-center px-2.5 py-0.5 rounded-full font-medium ${STATUS_COLORS[pool.status] || 'bg-gray-100 text-gray-800'}`}>
                            {pool.status}
                          </span>
                        </td>
                      </tr>
                    ))}
                  </tbody>
                </table>
              </div>
            )}
          </div>
        )}

        {/* Assign Entitlement Modal */}
        {showAssignModal && (
          <div className="fixed inset-0 bg-black bg-opacity-50 flex items-center justify-center z-50">
            <div className="bg-white rounded-lg shadow-xl max-w-md w-full mx-4">
              <div className="flex items-center justify-between px-5 py-3 border-b border-gray-200">
                <h3 className="text-lg font-semibold text-gray-900">Assign Entitlement</h3>
                <button
                  onClick={() => setShowAssignModal(false)}
                  className="text-gray-400 hover:text-gray-600"
                >
                  <XMarkIcon className="h-5 w-5" />
                </button>
              </div>
              <div className="px-5 py-4 space-y-4">
                <div>
                  <label className="block text-sm font-medium text-gray-700 mb-1">Tenant ID</label>
                  <input
                    type="text"
                    value={assignForm.tenantId}
                    onChange={(e) => setAssignForm({ ...assignForm, tenantId: e.target.value })}
                    placeholder="00000000-0000-0000-0000-000000000001"
                    className="w-full px-3 py-2 border border-gray-300 rounded-md text-sm font-mono"
                  />
                </div>
                <div>
                  <label className="block text-sm font-medium text-gray-700 mb-1">Package</label>
                  <select
                    value={assignForm.packageKey}
                    onChange={(e) => setAssignForm({ ...assignForm, packageKey: e.target.value })}
                    className="w-full px-3 py-2 border border-gray-300 rounded-md text-sm"
                  >
                    <option value="">Select a package...</option>
                    {packages.map((pkg) => (
                      <option key={pkg.id} value={pkg.package_key}>
                        {pkg.display_name} ({pkg.package_key})
                      </option>
                    ))}
                  </select>
                </div>
                <div>
                  <label className="block text-sm font-medium text-gray-700 mb-1">Billing Cycle</label>
                  <select
                    value={assignForm.billingCycle}
                    onChange={(e) => setAssignForm({ ...assignForm, billingCycle: e.target.value })}
                    className="w-full px-3 py-2 border border-gray-300 rounded-md text-sm"
                  >
                    <option value="monthly">Monthly</option>
                    <option value="annual">Annual</option>
                    <option value="custom">Custom</option>
                  </select>
                </div>
                <div className="flex items-center gap-2">
                  <input
                    type="checkbox"
                    id="isAddon"
                    checked={assignForm.isAddon}
                    onChange={(e) => setAssignForm({ ...assignForm, isAddon: e.target.checked })}
                    className="h-4 w-4 rounded border-gray-300"
                  />
                  <label htmlFor="isAddon" className="text-sm text-gray-700">Add-on entitlement</label>
                </div>
              </div>
              <div className="px-5 py-3 border-t border-gray-200 flex justify-end gap-2">
                <button
                  onClick={() => setShowAssignModal(false)}
                  className="px-3 py-1.5 text-sm font-medium text-gray-700 hover:bg-gray-100 rounded-md"
                >
                  Cancel
                </button>
                <button
                  onClick={handleAssignEntitlement}
                  disabled={saving}
                  className="px-3 py-1.5 bg-blue-600 text-white text-sm font-medium rounded-md hover:bg-blue-700 disabled:opacity-50"
                >
                  {saving ? 'Assigning...' : 'Assign'}
                </button>
              </div>
            </div>
          </div>
        )}
      </div>
  );
}
