import React, { useEffect, useMemo, useState, useCallback, useRef } from 'react';
import PropTypes from 'prop-types';
import {
  XMarkIcon,
  CheckIcon,
  CubeIcon,
} from '@heroicons/react/24/outline';
import { formatCurrency } from '../../utils/money';
import { trapFocus } from '../../utils/a11y';
import logger from '../../utils/logger';
import toast from 'react-hot-toast';

const EMPTY_PACKAGE = {
  package_key: '',
  display_name: '',
  description: '',
  package_type: 'base',
  tier_order: 0,
  price_monthly_cents: 0,
  price_annual_cents: 0,
  currency: 'INR',
  is_active: true,
  is_custom: false,
};

const PACKAGE_TYPES = ['base', 'addon'];
const CURRENCIES = ['INR', 'USD'];

function centsFromInput(value) {
  const n = Math.round(Number(value) * 100);
  return Number.isNaN(n) ? 0 : n;
}

function inputFromCents(cents) {
  return cents === 0 ? '' : (Number(cents) / 100).toFixed(2);
}

function PackageEditorModal({ package: pkg, catalog, onClose, onSave }) {
  const isNew = !pkg.id;
  const [form, setForm] = useState({ ...EMPTY_PACKAGE });
  const [featureMap, setFeatureMap] = useState(new Map());
  const [saving, setSaving] = useState(false);
  const [errors, setErrors] = useState({});

  useEffect(() => {
    if (pkg.id) {
      setForm({
        package_key: pkg.package_key || '',
        display_name: pkg.display_name || '',
        description: pkg.description || '',
        package_type: pkg.package_type || 'base',
        tier_order: pkg.tier_order ?? 0,
        price_monthly_cents: pkg.price_monthly_cents ?? 0,
        price_annual_cents: pkg.price_annual_cents ?? 0,
        currency: pkg.currency || 'INR',
        is_active: pkg.is_active ?? true,
        is_custom: pkg.is_custom ?? false,
      });
      const map = new Map();
      (pkg.package_features || []).forEach((f) => {
        map.set(f.feature_key, { is_included: f.is_included, is_addon: f.is_addon });
      });
      setFeatureMap(map);
    } else {
      setForm({ ...EMPTY_PACKAGE });
      setFeatureMap(new Map());
    }
    setErrors({});
  }, [pkg]);

  const dialogRef = useRef(null);
  useEffect(() => {
    if (dialogRef.current) {
      const cleanup = trapFocus(dialogRef.current);
      const firstInput = dialogRef.current.querySelector('input, button');
      firstInput?.focus();
      return cleanup;
    }
  }, []);

  const validate = () => {
    const next = {};
    if (!form.package_key.trim()) next.package_key = 'Package key is required';
    else if (!/^[a-z0-9-]+$/.test(form.package_key.trim())) next.package_key = 'Use only lowercase letters, numbers, and hyphens';
    if (!form.display_name.trim()) next.display_name = 'Display name is required';
    if (!PACKAGE_TYPES.includes(form.package_type)) next.package_type = 'Invalid package type';
    if (!CURRENCIES.includes(form.currency)) next.currency = 'Invalid currency';
    if (Number.isNaN(Number(form.tier_order))) next.tier_order = 'Tier must be a number';
    setErrors(next);
    return Object.keys(next).length === 0;
  };

  const handleChange = useCallback((field, value) => {
    setForm((prev) => ({ ...prev, [field]: value }));
    if (errors[field]) {
      setErrors((prev) => {
        const next = { ...prev };
        delete next[field];
        return next;
      });
    }
  }, [errors]);

  const toggleFeature = useCallback((featureKey) => {
    setFeatureMap((prev) => {
      const next = new Map(prev);
      const current = next.get(featureKey) || { is_included: false, is_addon: false };
      next.set(featureKey, { ...current, is_included: !current.is_included });
      return next;
    });
  }, []);

  const toggleAddon = useCallback((featureKey) => {
    setFeatureMap((prev) => {
      const next = new Map(prev);
      const current = next.get(featureKey) || { is_included: false, is_addon: false };
      next.set(featureKey, { ...current, is_addon: !current.is_addon });
      return next;
    });
  }, []);

  const featureChanges = useMemo(() => {
    return catalog.map((c) => {
      const existing = (pkg.package_features || []).find((f) => f.feature_key === c.feature_key);
      const desired = featureMap.get(c.feature_key) || { is_included: false, is_addon: false };
      return {
        ...c,
        is_included: desired.is_included,
        is_addon: desired.is_addon,
        isChanged: !existing || existing.is_included !== desired.is_included || existing.is_addon !== desired.is_addon,
      };
    });
  }, [catalog, featureMap, pkg.package_features]);

  const handleSubmit = async (e) => {
    e.preventDefault();
    if (!validate()) return;

    const payload = {
      ...form,
      package_key: form.package_key.trim().toLowerCase(),
      display_name: form.display_name.trim(),
      description: form.description.trim() || null,
      tier_order: Number(form.tier_order),
      currency: form.currency.toUpperCase(),
    };

    const changes = featureChanges.map((f) => ({
      feature_key: f.feature_key,
      is_included: f.is_included,
      is_addon: f.is_addon,
      isChanged: f.isChanged,
    }));

    const toastId = toast.loading('Saving package...');
    setSaving(true);
    try {
      await onSave(payload, changes);
    } catch (err) {
      logger.error('PackageEditorModal: save failed', err);
      toast.dismiss(toastId);
      toast.error('Could not save package. Please try again.');
    } finally {
      toast.dismiss(toastId);
      setSaving(false);
    }
  };

  const groupedCatalog = useMemo(() => {
    const groups = {};
    catalog.forEach((c) => {
      const module = c.module || 'Other';
      if (!groups[module]) groups[module] = [];
      groups[module].push(c);
    });
    return Object.entries(groups).sort(([a], [b]) => a.localeCompare(b));
  }, [catalog]);

  return (
    <div className="fixed inset-0 z-50 flex items-center justify-center p-4 bg-slate-900/50" onClick={(e) => { if (e.target === e.currentTarget) onClose(); }}>
      <div ref={dialogRef} role="dialog" aria-modal="true" aria-labelledby="package-editor-title" className="bg-white rounded-2xl shadow-xl w-full max-w-3xl max-h-[90vh] flex flex-col">
        <div className="flex items-center justify-between p-5 border-b border-slate-200">
          <h2 id="package-editor-title" className="text-lg font-semibold text-slate-900 flex items-center gap-2">
            <CubeIcon className="w-5 h-5 text-slate-800" />
            {isNew ? 'Create Package' : `Edit ${pkg.display_name}`}
          </h2>
          <button onClick={onClose} aria-label="Close modal" className="text-slate-400 hover:text-slate-800">
            <XMarkIcon className="w-5 h-5" />
          </button>
        </div>

        <form onSubmit={handleSubmit} className="overflow-y-auto p-5 space-y-6">
          <div className="grid grid-cols-1 md:grid-cols-2 gap-5">
            <div>
              <label className="v3-form-label">Package Key<span className="text-slate-800 ml-0.5">*</span></label>
              <input
                type="text"
                value={form.package_key}
                onChange={(e) => handleChange('package_key', e.target.value)}
                disabled={!isNew}
                className="v3-form-input disabled:bg-slate-100 disabled:text-slate-800"
                placeholder="e.g. placements"
              />
              {errors.package_key && <p className="text-xs text-slate-800 mt-1">{errors.package_key}</p>}
            </div>
            <div>
              <label className="v3-form-label">Display Name<span className="text-slate-800 ml-0.5">*</span></label>
              <input
                type="text"
                value={form.display_name}
                onChange={(e) => handleChange('display_name', e.target.value)}
                className="v3-form-input"
                placeholder="e.g. Placements"
              />
              {errors.display_name && <p className="text-xs text-slate-800 mt-1">{errors.display_name}</p>}
            </div>
          </div>

          <div>
            <label className="v3-form-label">Description</label>
            <textarea
              value={form.description}
              onChange={(e) => handleChange('description', e.target.value)}
              className="v3-form-textarea"
              rows={3}
              placeholder="What this package includes..."
            />
          </div>

          <div className="grid grid-cols-1 md:grid-cols-4 gap-5">
            <div>
              <label className="v3-form-label">Type</label>
              <select
                value={form.package_type}
                onChange={(e) => handleChange('package_type', e.target.value)}
                className="v3-form-select"
              >
                {PACKAGE_TYPES.map((t) => (
                  <option key={t} value={t}>{t}</option>
                ))}
              </select>
            </div>
            <div>
              <label className="v3-form-label">Tier Order</label>
              <input
                type="number"
                value={form.tier_order}
                onChange={(e) => handleChange('tier_order', e.target.value)}
                className="v3-form-input"
              />
            </div>
            <div>
              <label className="v3-form-label">Currency</label>
              <select
                value={form.currency}
                onChange={(e) => handleChange('currency', e.target.value)}
                className="v3-form-select"
              >
                {CURRENCIES.map((c) => (
                  <option key={c} value={c}>{c}</option>
                ))}
              </select>
            </div>
            <div className="flex items-end gap-4">
              <label className="flex items-center gap-2 text-sm text-slate-800">
                <input
                  type="checkbox"
                  checked={form.is_active}
                  onChange={(e) => handleChange('is_active', e.target.checked)}
                  className="w-4 h-4 rounded border-slate-300 text-slate-800 focus:ring-slate-500"
                />
                Active
              </label>
              <label className="flex items-center gap-2 text-sm text-slate-800">
                <input
                  type="checkbox"
                  checked={form.is_custom}
                  onChange={(e) => handleChange('is_custom', e.target.checked)}
                  className="w-4 h-4 rounded border-slate-300 text-slate-800 focus:ring-slate-500"
                />
                Custom
              </label>
            </div>
          </div>

          <div className="grid grid-cols-1 md:grid-cols-2 gap-5">
            <div>
              <label className="v3-form-label">Monthly Price ({formatCurrency(0, form.currency).replace(/[0-9.,]/g, '')})</label>
              <input
                type="number"
                step="0.01"
                min="0"
                value={inputFromCents(form.price_monthly_cents)}
                onChange={(e) => handleChange('price_monthly_cents', centsFromInput(e.target.value))}
                className="v3-form-input"
                placeholder="0.00"
              />
            </div>
            <div>
              <label className="v3-form-label">Annual Price ({formatCurrency(0, form.currency).replace(/[0-9.,]/g, '')})</label>
              <input
                type="number"
                step="0.01"
                min="0"
                value={inputFromCents(form.price_annual_cents)}
                onChange={(e) => handleChange('price_annual_cents', centsFromInput(e.target.value))}
                className="v3-form-input"
                placeholder="0.00"
              />
            </div>
          </div>

          <div>
            <h3 className="text-sm font-semibold text-slate-900 mb-3">Feature Catalog</h3>
            <p className="text-xs text-slate-800 mb-3">
              Toggle features to include them. Mark a feature as an add-on if it is only available as an additional purchase.
            </p>

            {groupedCatalog.length === 0 && (
              <p className="text-sm text-slate-800">No features in the catalog.</p>
            )}

            <div className="space-y-4 max-h-80 overflow-y-auto border border-slate-200 rounded-xl p-4">
              {groupedCatalog.map(([module, features]) => (
                <div key={module}>
                  <h4 className="text-xs font-semibold text-slate-800 uppercase tracking-wider mb-2">{module}</h4>
                  <div className="space-y-2">
                    {features.map((f) => {
                      const state = featureMap.get(f.feature_key) || { is_included: false, is_addon: false };
                      return (
                        <div
                          key={f.feature_key}
                          className={`flex items-center justify-between p-3 rounded-lg border ${state.is_included ? 'bg-slate-100 border-slate-200' : 'bg-white border-slate-200'}`}
                        >
                          <div className="flex items-center gap-3 min-w-0">
                            <button
                              type="button"
                              onClick={() => toggleFeature(f.feature_key)}
                              className={`w-5 h-5 rounded border flex items-center justify-center ${state.is_included ? 'bg-slate-800 border-slate-800' : 'border-slate-300 bg-white'}`}
                            >
                              {state.is_included && <CheckIcon className="w-3.5 h-3.5 text-white" />}
                            </button>
                            <div className="min-w-0">
                              <div className="text-sm font-medium text-slate-900 truncate">{f.display_name}</div>
                              <div className="text-xs text-slate-800 truncate">{f.feature_key}</div>
                            </div>
                          </div>

                          <label className="flex items-center gap-2 text-xs text-slate-800 shrink-0 ml-2">
                            <input
                              type="checkbox"
                              checked={state.is_addon}
                              onChange={() => toggleAddon(f.feature_key)}
                              className="w-4 h-4 rounded border-slate-300 text-slate-800 focus:ring-slate-500"
                            />
                            Add-on
                          </label>
                        </div>
                      );
                    })}
                  </div>
                </div>
              ))}
            </div>
          </div>
        </form>

        <div className="flex items-center justify-end gap-3 p-5 border-t border-slate-200 bg-slate-50 rounded-b-2xl">
          <button
            type="button"
            onClick={onClose}
            disabled={saving}
            className="v3-btn v3-btn-secondary"
          >
            Cancel
          </button>
          <button
            type="button"
            onClick={handleSubmit}
            disabled={saving}
            className="v3-btn v3-btn-primary"
          >
            {saving ? 'Saving...' : isNew ? 'Create Package' : 'Save Changes'}
          </button>
        </div>
      </div>
    </div>
  );
}

PackageEditorModal.propTypes = {
  package: PropTypes.object,
  catalog: PropTypes.array,
  onClose: PropTypes.func,
  onSave: PropTypes.func,
};

export default React.memo(PackageEditorModal);
