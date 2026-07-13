/**
 * PackageBuilder — Phase 5: Sellable Package Builder UI
 *
 * Allows super_admins to:
 *   - Define a new package (key, name, description, tier, pricing)
 *   - Select features from the feature_catalog
 *   - See real-time dependency validation warnings
 *   - Preview monthly/annual quote and package summary
 *   - Save the package + feature mappings in one flow
 *
 * Route: /admin/package-builder
 */

import React, { useState, useEffect, useMemo, useCallback } from 'react';
import {
  CubeIcon,
  PlusIcon,
  MinusIcon,
  CheckCircleIcon,
  ExclamationTriangleIcon,
  ArrowPathIcon,
  CurrencyDollarIcon,
  EyeIcon,
} from '@heroicons/react/24/outline';
import { useAuth } from '../../contexts/AuthContext';
import { getFeatureCatalog, createPackageWithFeatures } from '../../utils/supabase';
import logger from '../../utils/logger';
import { toFriendlyToast } from '../../utils/errors';
import toast from 'react-hot-toast';

const EMPTY_FORM = {
  package_key: '',
  display_name: '',
  description: '',
  tier_order: 1,
  price_monthly_cents: 4900,
  price_annual_cents: 49000,
  currency: 'USD',
  is_active: true,
  is_custom: false,
};

export default function PackageBuilder({ preview = false }) {
  const { getUserRole } = useAuth();
  const currentRole = getUserRole();
  const isSuperAdmin = preview || currentRole === 'super_admin';

  const [features, setFeatures] = useState([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState(null);

  const [form, setForm] = useState({ ...EMPTY_FORM });
  const [selectedFeatureKeys, setSelectedFeatureKeys] = useState(new Set());
  const [saving, setSaving] = useState(false);
  const [showPreview, setShowPreview] = useState(false);

  useEffect(() => {
    if (!isSuperAdmin) return;
    async function fetchFeatures() {
      setLoading(true);
      try {
        const { data, error: fetchError } = await getFeatureCatalog();
        if (fetchError) throw fetchError;
        setFeatures(data || []);
      } catch (err) {
        logger.error('Error loading feature catalog:', err);
        setError(err.message || 'Failed to load feature catalog');
        toFriendlyToast(toast, err, 'Could not load feature catalog.');
      } finally {
        setLoading(false);
      }
    }
    fetchFeatures();
  }, [isSuperAdmin]);

  const toggleFeature = useCallback((featureKey) => {
    setSelectedFeatureKeys((prev) => {
      const next = new Set(prev);
      if (next.has(featureKey)) next.delete(featureKey);
      else next.add(featureKey);
      return next;
    });
  }, []);

  const validation = useMemo(() => {
    const warnings = [];
    const selected = features.filter((f) => selectedFeatureKeys.has(f.feature_key));

    // Required dependencies
    selected.forEach((f) => {
      (f.feature_dependencies || []).forEach((dep) => {
        if (dep.dependency_type === 'requires' && !selectedFeatureKeys.has(dep.depends_on_feature_key)) {
          warnings.push({
            type: 'missing_required',
            severity: 'error',
            feature: f.feature_key,
            depends_on: dep.depends_on_feature_key,
            message: `${f.display_name} requires ${dep.depends_on_feature_key}`,
          });
        }
        if (dep.dependency_type === 'recommends' && !selectedFeatureKeys.has(dep.depends_on_feature_key)) {
          warnings.push({
            type: 'recommended',
            severity: 'warning',
            feature: f.feature_key,
            depends_on: dep.depends_on_feature_key,
            message: `${f.display_name} recommends ${dep.depends_on_feature_key}`,
          });
        }
        if (dep.dependency_type === 'conflicts_with' && selectedFeatureKeys.has(dep.depends_on_feature_key)) {
          warnings.push({
            type: 'conflict',
            severity: 'error',
            feature: f.feature_key,
            depends_on: dep.depends_on_feature_key,
            message: `${f.display_name} conflicts with ${dep.depends_on_feature_key}`,
          });
        }
        if (dep.dependency_type === 'unsafe_without' && !selectedFeatureKeys.has(dep.depends_on_feature_key)) {
          warnings.push({
            type: 'unsafe',
            severity: 'error',
            feature: f.feature_key,
            depends_on: dep.depends_on_feature_key,
            message: `${f.display_name} is unsafe without ${dep.depends_on_feature_key}`,
          });
        }
      });
    });

    const hasErrors = warnings.some((w) => w.severity === 'error');
    return { selected, warnings, hasErrors };
  }, [features, selectedFeatureKeys]);

  const quote = useMemo(() => {
    const monthly = Number(form.price_monthly_cents) || 0;
    const annual = Number(form.price_annual_cents) || 0;
    return {
      monthly,
      annual,
      savings: monthly > 0 && annual > 0 ? Math.max(0, monthly * 12 - annual) : 0,
    };
  }, [form.price_monthly_cents, form.price_annual_cents]);

  const canSave = useMemo(() => {
    return (
      form.package_key.trim() &&
      form.display_name.trim() &&
      !validation.hasErrors &&
      selectedFeatureKeys.size > 0
    );
  }, [form, validation, selectedFeatureKeys]);

  const handleInputChange = useCallback((field, value) => {
    setForm((prev) => ({ ...prev, [field]: value }));
  }, []);

  const handleSave = useCallback(async () => {
    if (preview) {
      toast('Preview mode — write actions are disabled');
      return;
    }
    if (!canSave) {
      toast.error('Please fix errors and select at least one feature.');
      return;
    }
    setSaving(true);
    try {
      const pkg = {
        ...form,
        package_key: form.package_key.trim().toLowerCase(),
      };
      const featureRows = Array.from(selectedFeatureKeys).map((key) => ({
        feature_key: key,
        is_included: true,
        is_addon: false,
      }));
      const { error: saveError } = await createPackageWithFeatures(pkg, featureRows);
      if (saveError) throw saveError;
      toast.success(`Package "${form.display_name}" created successfully`);
      setForm({ ...EMPTY_FORM });
      setSelectedFeatureKeys(new Set());
      setShowPreview(false);
    } catch (err) {
      logger.error('Error creating package:', err);
      toFriendlyToast(toast, err, 'Could not create package.');
    } finally {
      setSaving(false);
    }
  }, [form, selectedFeatureKeys, canSave, preview]);

  if (!isSuperAdmin) {
    return (
      <div className="bg-red-100 border-l-4 border-red-500 text-red-700 p-6 rounded-md shadow-md mx-auto max-w-2xl my-10">
        <h3 className="text-xl font-semibold">Access Denied</h3>
        <p className="mt-1">This builder is restricted to Super Administrators only.</p>
      </div>
    );
  }

  if (loading) {
    return (
      <div className="flex items-center justify-center min-h-[400px]">
        <div className="animate-spin rounded-full h-12 w-12 border-b-2 border-blue-600"></div>
        <p className="ml-4 text-gray-600">Loading feature catalog...</p>
      </div>
    );
  }

  if (error) {
    return (
      <div className="bg-red-50 border-l-4 border-red-500 p-6 rounded-md shadow-md mx-auto max-w-3xl my-10">
        <h3 className="text-lg font-semibold text-red-800">Error Loading Feature Catalog</h3>
        <p className="mt-2 text-sm text-red-700">{error}</p>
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
            Package Builder
          </h1>
          <p className="text-sm text-gray-500 mt-1">
            Create sellable packages with dependency validation and price preview
          </p>
        </div>
        <button
          onClick={() => setShowPreview(!showPreview)}
          className="inline-flex items-center px-3 py-2 border border-gray-300 shadow-sm text-sm font-medium rounded-md text-gray-700 bg-white hover:bg-gray-50"
        >
          <EyeIcon className="h-4 w-4 mr-2" />
          {showPreview ? 'Hide Preview' : 'Show Preview'}
        </button>
      </div>

      <div className="grid grid-cols-1 lg:grid-cols-3 gap-6">
        {/* Left: Package Form */}
        <div className="lg:col-span-1 space-y-4 bg-white rounded-lg shadow-md border p-5">
          <h2 className="text-lg font-semibold text-gray-900">Package Details</h2>

          <div>
            <label className="block text-sm font-medium text-gray-700">Package Key</label>
            <input
              type="text"
              value={form.package_key}
              onChange={(e) => handleInputChange('package_key', e.target.value)}
              placeholder="e.g. growth"
              className="mt-1 block w-full rounded-md border-gray-300 shadow-sm focus:border-blue-500 focus:ring-blue-500 sm:text-sm"
            />
            <p className="text-xs text-gray-500 mt-1">Lowercase, no spaces. Used in code.</p>
          </div>

          <div>
            <label className="block text-sm font-medium text-gray-700">Display Name</label>
            <input
              type="text"
              value={form.display_name}
              onChange={(e) => handleInputChange('display_name', e.target.value)}
              placeholder="e.g. Growth"
              className="mt-1 block w-full rounded-md border-gray-300 shadow-sm focus:border-blue-500 focus:ring-blue-500 sm:text-sm"
            />
          </div>

          <div>
            <label className="block text-sm font-medium text-gray-700">Description</label>
            <textarea
              value={form.description}
              onChange={(e) => handleInputChange('description', e.target.value)}
              rows={3}
              placeholder="What's included in this package?"
              className="mt-1 block w-full rounded-md border-gray-300 shadow-sm focus:border-blue-500 focus:ring-blue-500 sm:text-sm"
            />
          </div>

          <div className="grid grid-cols-2 gap-3">
            <div>
              <label className="block text-sm font-medium text-gray-700">Tier Order</label>
              <input
                type="number"
                value={form.tier_order}
                onChange={(e) => handleInputChange('tier_order', parseInt(e.target.value, 10) || 0)}
                className="mt-1 block w-full rounded-md border-gray-300 shadow-sm focus:border-blue-500 focus:ring-blue-500 sm:text-sm"
              />
            </div>
            <div>
              <label className="block text-sm font-medium text-gray-700">Currency</label>
              <select
                value={form.currency}
                onChange={(e) => handleInputChange('currency', e.target.value)}
                className="mt-1 block w-full rounded-md border-gray-300 shadow-sm focus:border-blue-500 focus:ring-blue-500 sm:text-sm"
              >
                <option value="USD">USD</option>
                <option value="INR">INR</option>
                <option value="EUR">EUR</option>
              </select>
            </div>
          </div>

          <div className="grid grid-cols-2 gap-3">
            <div>
              <label className="block text-sm font-medium text-gray-700">Monthly (cents)</label>
              <input
                type="number"
                value={form.price_monthly_cents}
                onChange={(e) => handleInputChange('price_monthly_cents', parseInt(e.target.value, 10) || 0)}
                className="mt-1 block w-full rounded-md border-gray-300 shadow-sm focus:border-blue-500 focus:ring-blue-500 sm:text-sm"
              />
            </div>
            <div>
              <label className="block text-sm font-medium text-gray-700">Annual (cents)</label>
              <input
                type="number"
                value={form.price_annual_cents}
                onChange={(e) => handleInputChange('price_annual_cents', parseInt(e.target.value, 10) || 0)}
                className="mt-1 block w-full rounded-md border-gray-300 shadow-sm focus:border-blue-500 focus:ring-blue-500 sm:text-sm"
              />
            </div>
          </div>

          <div className="flex items-center gap-4">
            <label className="flex items-center text-sm">
              <input
                type="checkbox"
                checked={form.is_active}
                onChange={(e) => handleInputChange('is_active', e.target.checked)}
                className="rounded border-gray-300 text-blue-600 focus:ring-blue-500"
              />
              <span className="ml-2">Active</span>
            </label>
            <label className="flex items-center text-sm">
              <input
                type="checkbox"
                checked={form.is_custom}
                onChange={(e) => handleInputChange('is_custom', e.target.checked)}
                className="rounded border-gray-300 text-blue-600 focus:ring-blue-500"
              />
              <span className="ml-2">Custom/Enterprise</span>
            </label>
          </div>
        </div>

        {/* Middle: Feature Catalog */}
        <div className="lg:col-span-1 space-y-4 bg-white rounded-lg shadow-md border p-5">
          <h2 className="text-lg font-semibold text-gray-900">
            Features ({selectedFeatureKeys.size} selected)
          </h2>
          <div className="max-h-[500px] overflow-y-auto space-y-2 pr-1">
            {features.length === 0 && (
              <p className="text-sm text-gray-500">No features in catalog yet.</p>
            )}
            {features.map((feature) => {
              const selected = selectedFeatureKeys.has(feature.feature_key);
              return (
                <button
                  key={feature.feature_key}
                  onClick={() => toggleFeature(feature.feature_key)}
                  className={`w-full text-left px-3 py-2 rounded-md border text-sm transition-colors ${
                    selected
                      ? 'bg-blue-50 border-blue-300 text-blue-900'
                      : 'bg-white border-gray-200 text-gray-700 hover:bg-gray-50'
                  }`}
                >
                  <div className="flex items-center justify-between">
                    <span className="font-medium">{feature.display_name}</span>
                    {selected ? (
                      <MinusIcon className="h-4 w-4 text-blue-600" />
                    ) : (
                      <PlusIcon className="h-4 w-4 text-gray-400" />
                    )}
                  </div>
                  <p className="text-xs text-gray-500 mt-0.5 truncate">{feature.feature_key}</p>
                </button>
              );
            })}
          </div>
        </div>

        {/* Right: Validation + Quote Preview */}
        <div className="lg:col-span-1 space-y-4">
          {/* Validation */}
          <div className="bg-white rounded-lg shadow-md border p-5">
            <h2 className="text-lg font-semibold text-gray-900 mb-3">Dependency Check</h2>
            {validation.warnings.length === 0 ? (
              <div className="flex items-center text-green-700 bg-green-50 p-3 rounded-md">
                <CheckCircleIcon className="h-5 w-5 mr-2" />
                <span className="text-sm font-medium">No dependency issues</span>
              </div>
            ) : (
              <div className="space-y-2 max-h-[250px] overflow-y-auto">
                {validation.warnings.map((w, i) => (
                  <div
                    key={i}
                    className={`flex items-start p-2 rounded-md text-sm ${
                      w.severity === 'error' ? 'bg-red-50 text-red-800' : 'bg-yellow-50 text-yellow-800'
                    }`}
                  >
                    <ExclamationTriangleIcon className="h-4 w-4 mr-2 mt-0.5 flex-shrink-0" />
                    <span>{w.message}</span>
                  </div>
                ))}
              </div>
            )}
          </div>

          {/* Quote Preview */}
          {showPreview && (
            <div className="bg-white rounded-lg shadow-md border p-5 space-y-3">
              <h2 className="text-lg font-semibold text-gray-900 flex items-center gap-2">
                <CurrencyDollarIcon className="h-5 w-5 text-green-600" />
                Quote Preview
              </h2>
              <div className="space-y-2 text-sm">
                <div className="flex justify-between">
                  <span className="text-gray-600">Package</span>
                  <span className="font-medium">{form.display_name || 'Untitled'}</span>
                </div>
                <div className="flex justify-between">
                  <span className="text-gray-600">Features</span>
                  <span className="font-medium">{selectedFeatureKeys.size}</span>
                </div>
                <div className="flex justify-between border-t pt-2">
                  <span className="text-gray-600">Monthly</span>
                  <span className="font-medium">
                    {quote.monthly === 0 ? 'Free' : `$${(quote.monthly / 100).toFixed(2)}`}
                  </span>
                </div>
                <div className="flex justify-between">
                  <span className="text-gray-600">Annual</span>
                  <span className="font-medium">
                    {quote.annual === 0 ? 'Custom' : `$${(quote.annual / 100).toFixed(2)}`}
                  </span>
                </div>
                {quote.savings > 0 && (
                  <div className="flex justify-between text-green-600">
                    <span>Annual savings</span>
                    <span className="font-medium">${(quote.savings / 100).toFixed(2)}</span>
                  </div>
                )}
              </div>
            </div>
          )}

          {/* Selected Features List */}
          <div className="bg-white rounded-lg shadow-md border p-5">
            <h2 className="text-lg font-semibold text-gray-900 mb-3">Selected Features</h2>
            {validation.selected.length === 0 ? (
              <p className="text-sm text-gray-500">No features selected.</p>
            ) : (
              <ul className="space-y-1 max-h-[250px] overflow-y-auto">
                {validation.selected.map((f) => (
                  <li key={f.feature_key} className="text-sm text-gray-700 flex items-center">
                    <CheckCircleIcon className="h-4 w-4 text-green-500 mr-2 flex-shrink-0" />
                    {f.display_name}
                  </li>
                ))}
              </ul>
            )}
          </div>

          {/* Save */}
          <button
            onClick={handleSave}
            disabled={!canSave || saving}
            className={`w-full inline-flex justify-center items-center px-4 py-3 border border-transparent text-sm font-medium rounded-md shadow-sm text-white ${
              canSave && !saving
                ? 'bg-blue-600 hover:bg-blue-700 focus:ring-2 focus:ring-offset-2 focus:ring-blue-500'
                : 'bg-gray-300 cursor-not-allowed'
            }`}
          >
            {saving ? (
              <>
                <ArrowPathIcon className="animate-spin h-4 w-4 mr-2" />
                Saving...
              </>
            ) : (
              <>
                <PlusIcon className="h-4 w-4 mr-2" />
                Create Package
              </>
            )}
          </button>
        </div>
      </div>
    </div>
  );
}
