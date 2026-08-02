/**
 * PackageBuilder — Drag-and-Drop Package Builder UI
 *
 * Allows platform_owners to:
 *   - Define a new package (key, name, description, tier, pricing)
 *   - Drag features from the catalog into the package (or drag out to remove)
 *   - See real-time dependency validation warnings
 *   - Preview monthly/annual quote and package summary
 *   - Save the package + feature mappings in one flow
 *
 * Uses native HTML5 Drag and Drop API — no external DnD library needed.
 *
 * Route: /admin/package-builder
 */

import React, { useState, useEffect, useMemo, useCallback } from 'react';
import {
  CubeIcon,
  CheckCircleIcon,
  ExclamationTriangleIcon,
  ArrowPathIcon,
  CurrencyDollarIcon,
  EyeIcon,
  ArrowsRightLeftIcon,
  XMarkIcon,
} from '@heroicons/react/24/outline';
import { usePermissions } from '../../hooks/usePermissions';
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
  currency: 'INR',
  is_active: true,
  is_custom: false,
};

export default function PackageBuilder({ preview = false }) {
  const { isSuperAdmin: isSuperAdminUser } = usePermissions();
  const isSuperAdmin = preview || isSuperAdminUser;

  const [features, setFeatures] = useState([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState(null);

  const [form, setForm] = useState({ ...EMPTY_FORM });
  const [selectedFeatureKeys, setSelectedFeatureKeys] = useState(new Set());
  const [saving, setSaving] = useState(false);
  const [showPreview, setShowPreview] = useState(false);
  const [draggedKey, setDraggedKey] = useState(null);
  const [dragOverZone, setDragOverZone] = useState(null); // 'available' | 'package' | null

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

  // ── Feature selection ──────────────────────────────────────────────
  const addFeature = useCallback((featureKey) => {
    setSelectedFeatureKeys((prev) => new Set(prev).add(featureKey));
  }, []);

  const removeFeature = useCallback((featureKey) => {
    setSelectedFeatureKeys((prev) => {
      const next = new Set(prev);
      next.delete(featureKey);
      return next;
    });
  }, []);

  // ── Drag and Drop handlers ─────────────────────────────────────────
  const handleDragStart = useCallback((e, featureKey) => {
    setDraggedKey(featureKey);
    e.dataTransfer.effectAllowed = 'move';
    e.dataTransfer.setData('text/plain', featureKey);
  }, []);

  const handleDragEnd = useCallback(() => {
    setDraggedKey(null);
    setDragOverZone(null);
  }, []);

  const handleDragOver = useCallback((e, zone) => {
    e.preventDefault();
    e.dataTransfer.dropEffect = 'move';
    setDragOverZone(zone);
  }, []);

  const handleDragLeave = useCallback((e, zone) => {
    // Only clear if leaving the zone entirely (not entering a child)
    if (e.currentTarget.contains(e.relatedTarget)) return;
    setDragOverZone((prev) => (prev === zone ? null : prev));
  }, []);

  const handleDrop = useCallback(
    (e, zone) => {
      e.preventDefault();
      const key = e.dataTransfer.getData('text/plain') || draggedKey;
      if (!key) return;
      if (zone === 'package') addFeature(key);
      else if (zone === 'available') removeFeature(key);
      setDraggedKey(null);
      setDragOverZone(null);
    },
    [draggedKey, addFeature, removeFeature]
  );

  // ── Validation ─────────────────────────────────────────────────────
  const validation = useMemo(() => {
    const warnings = [];
    const selected = features.filter((f) => selectedFeatureKeys.has(f.feature_key));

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

  // ── Derived lists ──────────────────────────────────────────────────
  const availableFeatures = useMemo(
    () => features.filter((f) => !selectedFeatureKeys.has(f.feature_key)),
    [features, selectedFeatureKeys]
  );
  const selectedFeatures = useMemo(
    () => features.filter((f) => selectedFeatureKeys.has(f.feature_key)),
    [features, selectedFeatureKeys]
  );

  // ── Render guards ──────────────────────────────────────────────────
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

  // ── Feature card component ─────────────────────────────────────────
  const FeatureCard = ({ feature, isInPackage, onDragStart, onRemove }) => {
    const deps = feature.feature_dependencies || [];
    const reqDeps = deps.filter((d) => d.dependency_type === 'requires');
    const recDeps = deps.filter((d) => d.dependency_type === 'recommends');

    return (
      <div
        draggable
        onDragStart={(e) => onDragStart(e, feature.feature_key)}
        onDragEnd={handleDragEnd}
        className={`group relative px-3 py-2.5 rounded-lg border text-sm cursor-grab active:cursor-grabbing transition-all ${
          isInPackage
            ? 'bg-blue-50 border-blue-300 text-blue-900'
            : 'bg-white border-gray-200 text-gray-700 hover:border-blue-300 hover:shadow-sm'
        } ${draggedKey === feature.feature_key ? 'opacity-40' : ''}`}
      >
        <div className="flex items-center justify-between">
          <span className="font-medium">{feature.display_name}</span>
          {isInPackage && (
            <button
              onClick={(e) => { e.stopPropagation(); onRemove(feature.feature_key); }}
              className="opacity-0 group-hover:opacity-100 transition-opacity text-gray-400 hover:text-red-500"
              title="Remove from package"
            >
              <XMarkIcon className="h-4 w-4" />
            </button>
          )}
        </div>
        <p className="text-xs text-gray-500 mt-0.5 truncate">{feature.feature_key}</p>
        {(reqDeps.length > 0 || recDeps.length > 0) && (
          <div className="mt-1.5 flex flex-wrap gap-1">
            {reqDeps.map((d) => (
              <span key={`req-${d.depends_on_feature_key}`} className="text-[10px] px-1.5 py-0.5 rounded bg-red-100 text-red-700 font-medium">
                requires {d.depends_on_feature_key.replace('_enabled', '')}
              </span>
            ))}
            {recDeps.map((d) => (
              <span key={`rec-${d.depends_on_feature_key}`} className="text-[10px] px-1.5 py-0.5 rounded bg-yellow-100 text-yellow-700">
                rec: {d.depends_on_feature_key.replace('_enabled', '')}
              </span>
            ))}
          </div>
        )}
      </div>
    );
  };

  // ── Main render ────────────────────────────────────────────────────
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
            Drag features into your package — dependency validation runs in real time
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
            <label htmlFor="pkg-key" className="block text-sm font-medium text-gray-700">Package Key</label>
            <input
              id="pkg-key"
              type="text"
              value={form.package_key}
              onChange={(e) => handleInputChange('package_key', e.target.value)}
              placeholder="e.g. placements"
              className="mt-1 block w-full rounded-md border-gray-300 shadow-sm focus:border-blue-500 focus:ring-blue-500 sm:text-sm"
            />
            <p className="text-xs text-gray-500 mt-1">Lowercase, no spaces. Used in code.</p>
          </div>

          <div>
            <label htmlFor="pkg-display-name" className="block text-sm font-medium text-gray-700">Display Name</label>
            <input
              id="pkg-display-name"
              type="text"
              value={form.display_name}
              onChange={(e) => handleInputChange('display_name', e.target.value)}
              placeholder="e.g. Growth"
              className="mt-1 block w-full rounded-md border-gray-300 shadow-sm focus:border-blue-500 focus:ring-blue-500 sm:text-sm"
            />
          </div>

          <div>
            <label htmlFor="pkg-description" className="block text-sm font-medium text-gray-700">Description</label>
            <textarea
              id="pkg-description"
              value={form.description}
              onChange={(e) => handleInputChange('description', e.target.value)}
              rows={3}
              placeholder="What's included in this package?"
              className="mt-1 block w-full rounded-md border-gray-300 shadow-sm focus:border-blue-500 focus:ring-blue-500 sm:text-sm"
            />
          </div>

          <div className="grid grid-cols-2 gap-3">
            <div>
              <label htmlFor="pkg-tier-order" className="block text-sm font-medium text-gray-700">Tier Order</label>
              <input
                id="pkg-tier-order"
                type="number"
                value={form.tier_order}
                onChange={(e) => handleInputChange('tier_order', parseInt(e.target.value, 10) || 0)}
                className="mt-1 block w-full rounded-md border-gray-300 shadow-sm focus:border-blue-500 focus:ring-blue-500 sm:text-sm"
              />
            </div>
            <div>
              <label htmlFor="pkg-currency" className="block text-sm font-medium text-gray-700">Currency</label>
              <select
                id="pkg-currency"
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
              <label htmlFor="pkg-monthly-cents" className="block text-sm font-medium text-gray-700">Monthly (cents)</label>
              <input
                id="pkg-monthly-cents"
                type="number"
                value={form.price_monthly_cents}
                onChange={(e) => handleInputChange('price_monthly_cents', parseInt(e.target.value, 10) || 0)}
                className="mt-1 block w-full rounded-md border-gray-300 shadow-sm focus:border-blue-500 focus:ring-blue-500 sm:text-sm"
              />
            </div>
            <div>
              <label htmlFor="pkg-annual-cents" className="block text-sm font-medium text-gray-700">Annual (cents)</label>
              <input
                id="pkg-annual-cents"
                type="number"
                value={form.price_annual_cents}
                onChange={(e) => handleInputChange('price_annual_cents', parseInt(e.target.value, 10) || 0)}
                className="mt-1 block w-full rounded-md border-gray-300 shadow-sm focus:border-blue-500 focus:ring-blue-500 sm:text-sm"
              />
            </div>
          </div>

          <div className="flex items-center gap-4">
            <label htmlFor="pkg-is-active" className="flex items-center text-sm">
              <input
                id="pkg-is-active"
                type="checkbox"
                checked={form.is_active}
                onChange={(e) => handleInputChange('is_active', e.target.checked)}
                className="rounded border-gray-300 text-blue-600 focus:ring-blue-500"
              />
              <span className="ml-2">Active</span>
            </label>
            <label htmlFor="pkg-is-custom" className="flex items-center text-sm">
              <input
                id="pkg-is-custom"
                type="checkbox"
                checked={form.is_custom}
                onChange={(e) => handleInputChange('is_custom', e.target.checked)}
                className="rounded border-gray-300 text-blue-600 focus:ring-blue-500"
              />
              <span className="ml-2">Custom/Enterprise</span>
            </label>
          </div>
        </div>

        {/* Center: Drag-and-Drop Zone — Available → Package */}
        <div className="lg:col-span-1 space-y-3">
          {/* Available Features (drag source) */}
          <div
            onDragOver={(e) => handleDragOver(e, 'available')}
            onDragLeave={(e) => handleDragLeave(e, 'available')}
            onDrop={(e) => handleDrop(e, 'available')}
            className={`bg-white rounded-lg shadow-md border p-4 transition-colors min-h-[200px] ${
              dragOverZone === 'available' ? 'border-blue-400 border-2 bg-blue-50' : 'border-gray-200'
            }`}
          >
            <div className="flex items-center justify-between mb-3">
              <h2 className="text-sm font-semibold text-gray-900">
                Available Features
              </h2>
              <span className="text-xs text-gray-500">{availableFeatures.length} remaining</span>
            </div>
            {availableFeatures.length === 0 ? (
              <div className="text-center py-8 text-sm text-gray-400">
                <ArrowsRightLeftIcon className="h-8 w-8 mx-auto mb-2 text-gray-300" />
                All features are in the package
              </div>
            ) : (
              <div className="space-y-2 max-h-[300px] overflow-y-auto pr-1">
                {availableFeatures.map((feature) => (
                  <FeatureCard
                    key={feature.feature_key}
                    feature={feature}
                    isInPackage={false}
                    onDragStart={handleDragStart}
                  />
                ))}
              </div>
            )}
          </div>

          {/* Visual arrow indicator */}
          <div className="flex items-center justify-center text-gray-400">
            <ArrowsRightLeftIcon className="h-5 w-5" />
            <span className="text-xs ml-1">Drag features between zones</span>
          </div>

          {/* Package Contents (drop target) */}
          <div
            onDragOver={(e) => handleDragOver(e, 'package')}
            onDragLeave={(e) => handleDragLeave(e, 'package')}
            onDrop={(e) => handleDrop(e, 'package')}
            className={`bg-white rounded-lg shadow-md border p-4 transition-colors min-h-[200px] ${
              dragOverZone === 'package' ? 'border-blue-400 border-2 bg-blue-50' : 'border-gray-200'
            }`}
          >
            <div className="flex items-center justify-between mb-3">
              <h2 className="text-sm font-semibold text-gray-900">
                In This Package
              </h2>
              <span className="text-xs text-gray-500">{selectedFeatures.length} selected</span>
            </div>
            {selectedFeatures.length === 0 ? (
              <div className="text-center py-8 text-sm text-gray-400">
                <CubeIcon className="h-8 w-8 mx-auto mb-2 text-gray-300" />
                Drag features here to add them
              </div>
            ) : (
              <div className="space-y-2 max-h-[300px] overflow-y-auto pr-1">
                {selectedFeatures.map((feature) => (
                  <FeatureCard
                    key={feature.feature_key}
                    feature={feature}
                    isInPackage={true}
                    onDragStart={handleDragStart}
                    onRemove={removeFeature}
                  />
                ))}
              </div>
            )}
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
                <CubeIcon className="h-4 w-4 mr-2" />
                Create Package
              </>
            )}
          </button>
        </div>
      </div>
    </div>
  );
}
