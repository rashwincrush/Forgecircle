import React, { useEffect, useMemo, useState, useCallback } from 'react';
import PropTypes from 'prop-types';
import {
  CubeIcon,
  PlusIcon,
  PencilIcon,
  ShieldExclamationIcon,
} from '@heroicons/react/24/outline';
import { usePermissions } from '../../hooks/usePermissions';
import {
  getPackages,
  getFeatureCatalog,
  createPackageWithFeatures,
  updatePackage,
  updatePackageFeatureMapping,
  removePackageFeatureMapping,
} from '../../utils/supabase';
import logger from '../../utils/logger';
import { toFriendlyToast } from '../../utils/errors';
import toast from 'react-hot-toast';
import { formatCurrency } from '../../utils/money';
import PackageEditorModal from './PackageEditorModal';

const TYPE_LABELS = {
  base: 'Base package',
  addon: 'Add-on',
};

const TYPE_COLORS = {
  base: 'bg-slate-100 text-slate-800 border-slate-200',
  addon: 'bg-slate-100 text-slate-800 border-violet-100',
};

const PackageCard = React.memo(function PackageCard({ pkg, catalog, onEdit }) {
  const included = (pkg.package_features || []).filter((f) => f.is_included);
  const count = included.length;
  const monthly = Number(pkg.price_monthly_cents) || 0;
  const annual = Number(pkg.price_annual_cents) || 0;

  return (
    <div className="v3-card bg-white rounded-xl border border-slate-200 p-5 hover:shadow-md transition-shadow">
      <div className="flex items-start justify-between gap-4">
        <div className="min-w-0">
          <div className="flex items-center gap-2 flex-wrap">
            <h3 className="text-lg font-semibold text-slate-900 truncate">{pkg.display_name}</h3>
            <span className={`text-xs px-2 py-0.5 rounded-full border ${TYPE_COLORS[pkg.package_type] || TYPE_COLORS.base}`}>
              {TYPE_LABELS[pkg.package_type] || pkg.package_type}
            </span>
            {!pkg.is_active && (
              <span className="text-xs px-2 py-0.5 rounded-full bg-slate-100 text-slate-800 border border-slate-200">
                Inactive
              </span>
            )}
          </div>
          <p className="text-sm text-slate-800 mt-1 truncate">{pkg.package_key}</p>
        </div>
        <button
          onClick={() => onEdit(pkg)}
          className="v3-btn v3-btn-ghost text-slate-800 p-2"
          title="Edit package"
        >
          <PencilIcon className="w-4 h-4" />
        </button>
      </div>

      {pkg.description && (
        <p className="text-sm text-slate-800 mt-3 line-clamp-2">{pkg.description}</p>
      )}

      <div className="grid grid-cols-2 gap-3 mt-4">
        <div className="bg-slate-50 rounded-lg p-3">
          <div className="text-xs text-slate-800">Monthly</div>
          <div className="text-sm font-semibold text-slate-900">
            {monthly === 0 ? 'Free' : formatCurrency(monthly, pkg.currency)}
          </div>
        </div>
        <div className="bg-slate-50 rounded-lg p-3">
          <div className="text-xs text-slate-800">Annual</div>
          <div className="text-sm font-semibold text-slate-900">
            {annual === 0 ? 'Free' : formatCurrency(annual, pkg.currency)}
          </div>
        </div>
      </div>

      <div className="mt-4 pt-4 border-t border-slate-100">
        <div className="text-xs text-slate-800 mb-2">
          {count} included feature{count !== 1 ? 's' : ''}
        </div>
        <div className="flex flex-wrap gap-1.5">
          {included.slice(0, 8).map((f) => {
            const feat = catalog.find((c) => c.feature_key === f.feature_key);
            return (
              <span
                key={f.feature_key}
                className={`text-xs px-2 py-0.5 rounded-full border ${f.is_addon ? 'bg-slate-100 text-slate-800 border-violet-100' : 'bg-slate-100 text-slate-800 border-slate-200'}`}
                title={feat?.description || f.feature_key}
              >
                {feat?.display_name || f.feature_key}
              </span>
            );
          })}
          {count > 8 && (
            <span className="text-xs px-2 py-0.5 rounded-full bg-slate-100 text-slate-800 border border-slate-200">
              +{count - 8}
            </span>
          )}
        </div>
      </div>
    </div>
  );
});

export default function PlatformPackagesPage() {
  const { hasPermission } = usePermissions();
  const [packages, setPackages] = useState([]);
  const [catalog, setCatalog] = useState([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState(null);
  const [modalPackage, setModalPackage] = useState(null);

  const fetchData = useCallback(async () => {
    setLoading(true);
    setError(null);
    try {
      const [pkgRes, catRes] = await Promise.all([getPackages(), getFeatureCatalog()]);
      if (pkgRes.error) throw pkgRes.error;
      if (catRes.error) throw catRes.error;
      setPackages(pkgRes.data || []);
      setCatalog(catRes.data || []);
    } catch (err) {
      logger.error('PlatformPackagesPage fetch failed:', err);
      setError(err.message || 'Failed to load packages');
      toFriendlyToast(toast, err, 'Could not load packages.');
    } finally {
      setLoading(false);
    }
  }, []);

  useEffect(() => {
    fetchData();
  }, [fetchData]);

  const handleSave = useCallback(async (pkg, featureChanges) => {
    const toastId = toast.loading('Saving package...');
    try {
      if (pkg.id) {
        const { error: updateError } = await updatePackage(pkg.id, pkg);
        if (updateError) throw updateError;

        await Promise.all(
          featureChanges
            .filter((x) => x.isChanged)
            .map(async (f) => {
              if (f.is_included) {
                const { error } = await updatePackageFeatureMapping(pkg.package_key, f.feature_key, true, f.is_addon);
                if (error) throw error;
              } else {
                const { error } = await removePackageFeatureMapping(pkg.package_key, f.feature_key);
                if (error) throw error;
              }
            })
        );
      } else {
        const { error: createError } = await createPackageWithFeatures(
          pkg,
          featureChanges
            .filter((f) => f.is_included)
            .map((f) => ({ feature_key: f.feature_key, is_included: true, is_addon: f.is_addon }))
        );
        if (createError) throw createError;
      }

      toast.dismiss(toastId);
      toast.success(`Package "${pkg.display_name}" saved`);
      setModalPackage(null);
      fetchData();
    } catch (err) {
      logger.error('PlatformPackagesPage save failed:', err);
      toast.dismiss(toastId);
      if (err.status === 401 || err.status === 403) {
        toast.error('Session expired. Please log in again.');
        window.location.href = '/login';
        return;
      }
      toFriendlyToast(toast, err, 'Could not save package.');
    }
  }, [fetchData]);

  const basePackages = useMemo(
    () => packages.filter((p) => p.package_type === 'base').sort((a, b) => a.tier_order - b.tier_order),
    [packages]
  );
  const addonPackages = useMemo(
    () => packages.filter((p) => p.package_type !== 'base'),
    [packages]
  );

  if (!hasPermission('platform.packages.manage')) {
    return (
      <div className="min-h-screen bg-slate-50 p-6 md:p-8">
        <div className="max-w-2xl mx-auto bg-slate-100 border-l-4 border-slate-700 p-6 rounded-lg mt-10">
          <div className="flex items-start gap-3">
            <ShieldExclamationIcon className="w-6 h-6 text-slate-800" />
            <div>
              <h3 className="text-lg font-semibold text-slate-900">Access Denied</h3>
              <p className="text-sm text-slate-900 mt-1">Package management requires platform packages access.</p>
            </div>
          </div>
        </div>
      </div>
    );
  }

  if (loading) {
    return (
      <div className="min-h-screen bg-slate-50 p-6 md:p-8">
        <div className="max-w-7xl mx-auto">
          <div className="animate-pulse h-8 w-48 bg-slate-200 rounded mb-6" />
          <div className="grid grid-cols-1 md:grid-cols-2 xl:grid-cols-3 gap-5">
            {[...Array(3)].map((_, i) => (
              <div key={i} className="h-64 bg-white rounded-xl border border-slate-200 p-5">
                <div className="h-6 w-1/2 bg-slate-200 rounded mb-4" />
                <div className="h-4 w-3/4 bg-slate-200 rounded mb-3" />
                <div className="h-20 bg-slate-100 rounded mb-3" />
                <div className="h-8 w-1/3 bg-slate-100 rounded" />
              </div>
            ))}
          </div>
        </div>
      </div>
    );
  }

  if (error) {
    return (
      <div className="min-h-screen bg-slate-50 p-6 md:p-8">
        <div className="max-w-2xl mx-auto bg-slate-100 border-l-4 border-slate-700 p-6 rounded-lg mt-10">
          <h3 className="text-lg font-semibold text-slate-900">Error</h3>
          <p className="text-sm text-slate-900 mt-1">{error}</p>
          <button
            onClick={fetchData}
            className="v3-btn v3-btn-secondary mt-4"
          >
            Retry
          </button>
        </div>
      </div>
    );
  }

  return (
    <div className="min-h-screen bg-slate-50 p-6 md:p-8">
      <div className="max-w-7xl mx-auto">
        <div className="flex flex-col sm:flex-row sm:items-center sm:justify-between gap-4 mb-6">
          <div>
            <h1 className="text-2xl font-semibold text-slate-900 flex items-center gap-2">
              <CubeIcon className="w-7 h-7 text-slate-800" />
              Packages
            </h1>
            <p className="text-slate-800 mt-1">Create and manage sellable packages and feature mappings.</p>
          </div>
          <button
            onClick={() => setModalPackage({})}
            className="v3-btn v3-btn-primary inline-flex items-center gap-2"
          >
            <PlusIcon className="w-5 h-5" />
            Create Package
          </button>
        </div>

        {basePackages.length > 0 && (
          <section className="mb-8">
            <h2 className="text-sm font-semibold text-slate-800 uppercase tracking-wider mb-3">Base Packages</h2>
            <div className="grid grid-cols-1 md:grid-cols-2 xl:grid-cols-3 gap-5">
              {basePackages.map((pkg) => (
                <PackageCard key={pkg.id} pkg={pkg} catalog={catalog} onEdit={setModalPackage} />
              ))}
            </div>
          </section>
        )}

        {addonPackages.length > 0 && (
          <section className="mb-8">
            <h2 className="text-sm font-semibold text-slate-800 uppercase tracking-wider mb-3">Add-ons</h2>
            <div className="grid grid-cols-1 md:grid-cols-2 xl:grid-cols-3 gap-5">
              {addonPackages.map((pkg) => (
                <PackageCard key={pkg.id} pkg={pkg} catalog={catalog} onEdit={setModalPackage} />
              ))}
            </div>
          </section>
        )}

        {packages.length === 0 && (
          <div className="text-center py-16 bg-white rounded-xl border border-slate-200">
            <CubeIcon className="w-12 h-12 text-slate-300 mx-auto" />
            <p className="text-slate-800 mt-3">No packages found. Create your first package to get started.</p>
          </div>
        )}
      </div>

      {modalPackage && (
        <PackageEditorModal
          package={modalPackage}
          catalog={catalog}
          onClose={() => setModalPackage(null)}
          onSave={handleSave}
        />
      )}
    </div>
  );
}

PackageCard.propTypes = {
  pkg: PropTypes.object,
  catalog: PropTypes.array,
  onEdit: PropTypes.func,
};

PlatformPackagesPage.propTypes = {};
