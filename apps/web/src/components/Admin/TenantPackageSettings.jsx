import React, { useEffect, useState } from 'react';
import { useAuth } from '../../contexts/AuthContext';
import { useTenant } from '../../contexts/TenantContext';
import { supabase } from '../../utils/supabase';
import logger from '../../utils/logger';
import { toast } from 'react-hot-toast';
import { ConfirmationDialog } from '../shared/ConfirmationDialog';
import {
  CubeIcon,
  CheckCircleIcon,
  ArrowPathIcon,
  DocumentTextIcon,
  ChartBarIcon,
} from '@heroicons/react/24/outline';

const PACKAGE_COLORS = {
  alumni_connect: { bg: 'bg-blue-50', border: 'border-blue-200', text: 'text-blue-700', badge: 'bg-blue-100 text-blue-700' },
  placements: { bg: 'bg-purple-50', border: 'border-purple-200', text: 'text-purple-700', badge: 'bg-purple-100 text-purple-700' },
  complete_campus: { bg: 'bg-emerald-50', border: 'border-emerald-200', text: 'text-emerald-700', badge: 'bg-emerald-100 text-emerald-700' },
  default: { bg: 'bg-gray-50', border: 'border-gray-200', text: 'text-gray-700', badge: 'bg-gray-100 text-gray-700' },
};

const formatPrice = (cents, currency = 'INR') => {
  if (cents === 0) return 'Free';
  const symbol = currency === 'INR' ? '₹' : '$';
  return `${symbol}${(cents / 100).toLocaleString()}`;
};

export default function TenantPackageSettings() {
  const { hasPermission } = useAuth();
  const { tenant, isLoading: tenantLoading } = useTenant();
  const [packages, setPackages] = useState([]);
  const [currentEntitlements, setCurrentEntitlements] = useState([]);
  const [loading, setLoading] = useState(true);
  const [selectedPackage, setSelectedPackage] = useState(null);
  const [selectedAddons, setSelectedAddons] = useState([]);
  const [selectedBillingCycle, setSelectedBillingCycle] = useState('monthly');
  const [changeModalOpen, setChangeModalOpen] = useState(false);
  const [confirmOpen, setConfirmOpen] = useState(false);
  const [changing, setChanging] = useState(false);
  const [invoices, setInvoices] = useState([]);
  const [usage, setUsage] = useState([]);
  const [billingLoading, setBillingLoading] = useState(true);

  const canManage = hasPermission('tenant.settings.manage');

  useEffect(() => {
    if (!tenant?.id) return;
    const load = async () => {
      setLoading(true);
      try {
        const [packagesRes, entitlementsRes] = await Promise.all([
          supabase
            .from('packages')
            .select('id, package_key, display_name, description, package_type, tier_order, price_monthly_cents, price_annual_cents, currency, is_active, is_public')
            .eq('is_active', true)
            .eq('is_public', true)
            .order('tier_order', { ascending: true }),
          supabase
            .from('tenant_entitlements')
            .select('id, tenant_id, package_id, is_active, starts_at, expires_at, source')
            .eq('tenant_id', tenant.id)
            .eq('is_active', true),
        ]);

        if (packagesRes.error) throw packagesRes.error;
        if (entitlementsRes.error) throw entitlementsRes.error;

        setPackages(packagesRes.data || []);
        setCurrentEntitlements(entitlementsRes.data || []);
      } catch (err) {
        logger.error('TenantPackageSettings load failed', err);
      } finally {
        setLoading(false);
      }
    };
    load();
  }, [tenant]);

  // Load billing history + usage summary (CIRCLE-1268 + CIRCLE-1269)
  useEffect(() => {
    if (!tenant?.id) return;
    const loadBilling = async () => {
      setBillingLoading(true);
      try {
        const [invoicesRes, usageRes] = await Promise.all([
          supabase.rpc('get_tenant_invoices', { p_tenant_id: tenant.id }),
          supabase.rpc('get_tenant_usage', { p_tenant_id: tenant.id, p_period_days: 90 }),
        ]);
        if (invoicesRes.error) throw invoicesRes.error;
        if (usageRes.error) throw usageRes.error;
        setInvoices(invoicesRes.data || []);
        setUsage(usageRes.data || []);
      } catch (err) {
        logger.error('Billing/usage load failed', err);
      } finally {
        setBillingLoading(false);
      }
    };
    loadBilling();
  }, [tenant]);

  const basePackages = packages.filter((p) => p.package_type === 'base' && p.package_key !== 'default');
  const addonPackages = packages.filter((p) => p.package_type === 'addon');

  // Determine current package
  const currentPackageId = currentEntitlements[0]?.package_id;
  const currentPackage = packages.find((p) => p.id === currentPackageId);
  const currentPackageKey = currentPackage?.package_key || tenant?.plan || 'alumni_connect';

  const currentAddons = currentEntitlements
    .slice(1)
    .map((e) => packages.find((p) => p.id === e.package_id))
    .filter(Boolean);

  const handleOpenChangeModal = () => {
    setSelectedPackage(currentPackageKey);
    setSelectedAddons(currentAddons.map((a) => a.package_key));
    setSelectedBillingCycle('monthly');
    setChangeModalOpen(true);
  };

  const handleToggleAddon = (key) => {
    setSelectedAddons((prev) =>
      prev.includes(key) ? prev.filter((k) => k !== key) : [...prev, key]
    );
  };

  const handleConfirmChange = () => {
    setChangeModalOpen(false);
    setConfirmOpen(true);
  };

  const handleChangePackage = async () => {
    setChanging(true);
    try {
      const { error: rpcError } = await supabase.rpc('change_tenant_package', {
        p_tenant_id: tenant.id,
        p_new_package_key: selectedPackage,
        p_addon_keys: selectedAddons,
        p_billing_cycle: selectedBillingCycle,
        p_force: false,
      });
      if (rpcError) throw rpcError;
      toast.success('Package updated successfully.');
      setConfirmOpen(false);
      // Reload to reflect changes
      window.location.reload();
    } catch (err) {
      logger.error('Package change failed', err);
      toast.error(err.message || 'Failed to change package.');
    } finally {
      setChanging(false);
    }
  };

  if (tenantLoading || loading) {
    return (
      <div className="flex items-center justify-center p-12 text-[var(--fc-text-muted)]">
        Loading package information…
      </div>
    );
  }

  if (!canManage) {
    return (
      <div className="flex items-center justify-center p-12 text-[var(--fc-text-muted)]">
        You need tenant settings permission to manage packages.
      </div>
    );
  }

  return (
    <div className="space-y-6 p-4">
      {/* Current Package Card */}
      <div className="fc-card p-6">
        <div className="flex items-center gap-2 mb-4">
          <CubeIcon className="h-5 w-5 text-[var(--fc-primary)]" />
          <h2 className="text-lg font-bold text-[var(--fc-text-heading)]">Current Package</h2>
        </div>
        <div className="flex items-start justify-between">
          <div>
            <div className="flex items-center gap-2">
              <span className={`fc-pill ${PACKAGE_COLORS[currentPackageKey]?.badge || PACKAGE_COLORS.default.badge}`}>
                {currentPackage?.display_name || currentPackageKey}
              </span>
            </div>
            <p className="mt-2 text-sm text-[var(--fc-text-muted)]">
              {currentPackage?.description || 'No description available.'}
            </p>
            {currentAddons.length > 0 && (
              <div className="mt-3">
                <div className="text-xs font-semibold uppercase tracking-wide text-[var(--fc-text-muted)]">Add-ons</div>
                <div className="mt-1 flex flex-wrap gap-2">
                  {currentAddons.map((a) => (
                    <span key={a.id} className="fc-pill fc-pill-gray">
                      {a.display_name}
                    </span>
                  ))}
                </div>
              </div>
            )}
          </div>
          <button
            onClick={handleOpenChangeModal}
            className="flex items-center gap-2 rounded-lg bg-[var(--fc-primary)] px-4 py-2 text-sm font-semibold text-white hover:opacity-90"
          >
            <ArrowPathIcon className="h-4 w-4" />
            Change Package
          </button>
        </div>
      </div>

      {/* Available Packages */}
      <div className="fc-card p-6">
        <h3 className="mb-4 text-lg font-bold text-[var(--fc-text-heading)]">Available Packages</h3>
        <div className="grid grid-cols-1 gap-4 md:grid-cols-3">
          {basePackages.map((pkg) => {
            const colors = PACKAGE_COLORS[pkg.package_key] || PACKAGE_COLORS.default;
            const isCurrent = pkg.package_key === currentPackageKey;
            return (
              <div
                key={pkg.id}
                className={`rounded-xl border-2 p-4 ${colors.border} ${colors.bg} ${isCurrent ? 'ring-2 ring-[var(--fc-primary)]' : ''}`}
              >
                <div className="flex items-center justify-between">
                  <h4 className={`text-sm font-bold ${colors.text}`}>{pkg.display_name}</h4>
                  {isCurrent && <CheckCircleIcon className="h-5 w-5 text-[var(--fc-primary)]" />}
                </div>
                <p className="mt-1 text-xs text-[var(--fc-text-muted)]">{pkg.description}</p>
                <div className="mt-3 text-sm font-semibold">
                  {formatPrice(pkg.price_monthly_cents, pkg.currency)}/mo
                  <span className="text-xs font-normal text-[var(--fc-text-muted)]">
                    {' · '}{formatPrice(pkg.price_annual_cents, pkg.currency)}/yr
                  </span>
                </div>
              </div>
            );
          })}
        </div>
      </div>

      {/* Billing History (CIRCLE-1268) */}
      <div className="fc-card p-6">
        <div className="mb-4 flex items-center gap-2">
          <DocumentTextIcon className="h-5 w-5 text-[var(--fc-primary)]" />
          <h3 className="text-lg font-bold text-[var(--fc-text-heading)]">Billing History</h3>
        </div>
        <p className="mb-3 text-xs text-[var(--fc-text-muted)]">
          Billing periods derived from your package entitlements. Each row represents an active or past entitlement period.
        </p>
        {billingLoading ? (
          <p className="text-[var(--fc-text-muted)]">Loading billing history…</p>
        ) : invoices.length === 0 ? (
          <div>
            <p className="text-[var(--fc-text-muted)]">No billing records found.</p>
            <div style={{ fontSize: '13px', marginTop: '4px', color: '#6b7280' }}>
              Billing records will appear here once a package is assigned to this tenant.
            </div>
          </div>
        ) : (
          <div className="overflow-x-auto">
            <table className="w-full text-sm">
              <thead>
                <tr className="border-b border-[var(--fc-border)] text-left text-xs uppercase tracking-wide text-[var(--fc-text-muted)]">
                  <th className="pb-2 pr-4 font-semibold">Invoice</th>
                  <th className="pb-2 pr-4 font-semibold">Package</th>
                  <th className="pb-2 pr-4 font-semibold">Cycle</th>
                  <th className="pb-2 pr-4 font-semibold">Period</th>
                  <th className="pb-2 pr-4 font-semibold">Amount</th>
                  <th className="pb-2 pr-4 font-semibold">Status</th>
                </tr>
              </thead>
              <tbody>
                {invoices.map((inv) => (
                  <tr key={inv.invoice_id} className="border-b border-[var(--fc-border-soft)]">
                    <td className="py-2 pr-4 font-mono text-xs text-[var(--fc-text-muted)]">{inv.invoice_id}</td>
                    <td className="py-2 pr-4">
                      <span className="text-sm font-semibold text-[var(--fc-text-heading)]">{inv.display_name}</span>
                      {inv.is_addon && <span className="ml-2 fc-pill fc-pill-gray text-xs">Add-on</span>}
                    </td>
                    <td className="py-2 pr-4 capitalize text-[var(--fc-text-body)]">{inv.billing_cycle}</td>
                    <td className="py-2 pr-4 text-xs text-[var(--fc-text-muted)]">
                      {inv.period_start ? new Date(inv.period_start).toLocaleDateString() : '—'}
                      {' → '}
                      {inv.period_end && inv.period_end.getFullYear() < 9999 ? new Date(inv.period_end).toLocaleDateString() : '—'}
                    </td>
                    <td className="py-2 pr-4 font-semibold text-[var(--fc-text-body)]">
                      {inv.amount_cents === 0 ? 'Free' : formatPrice(inv.amount_cents, inv.currency)}
                    </td>
                    <td className="py-2 pr-4">
                      <span className={`fc-pill text-xs ${inv.status === 'active' ? 'fc-pill-green' : 'fc-pill-gray'}`}>
                        {inv.status}
                      </span>
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        )}
      </div>

      {/* Usage Summary (CIRCLE-1269) */}
      <div className="fc-card p-6">
        <div className="mb-4 flex items-center gap-2">
          <ChartBarIcon className="h-5 w-5 text-[var(--fc-primary)]" />
          <h3 className="text-lg font-bold text-[var(--fc-text-heading)]">AI Usage Summary</h3>
        </div>
        <p className="mb-3 text-xs text-[var(--fc-text-muted)]">
          Aggregated AI feature usage over the last 90 days.
        </p>
        {billingLoading ? (
          <p className="text-[var(--fc-text-muted)]">Loading usage…</p>
        ) : usage.length === 0 ? (
          <p className="text-[var(--fc-text-muted)]">No AI usage recorded in the last 90 days.</p>
        ) : (
          <div className="overflow-x-auto">
            <table className="w-full text-sm">
              <thead>
                <tr className="border-b border-[var(--fc-border)] text-left text-xs uppercase tracking-wide text-[var(--fc-text-muted)]">
                  <th className="pb-2 pr-4 font-semibold">Feature</th>
                  <th className="pb-2 pr-4 font-semibold">Total Calls</th>
                  <th className="pb-2 pr-4 font-semibold">Successful</th>
                  <th className="pb-2 pr-4 font-semibold">Failed</th>
                  <th className="pb-2 pr-4 font-semibold">Input Tokens</th>
                  <th className="pb-2 pr-4 font-semibold">Output Tokens</th>
                  <th className="pb-2 pr-4 font-semibold">Last Used</th>
                </tr>
              </thead>
              <tbody>
                {usage.map((u) => (
                  <tr key={u.feature} className="border-b border-[var(--fc-border-soft)]">
                    <td className="py-2 pr-4 font-mono text-xs text-[var(--fc-text-heading)]">{u.feature}</td>
                    <td className="py-2 pr-4 font-semibold text-[var(--fc-text-body)]">{u.total_calls.toLocaleString()}</td>
                    <td className="py-2 pr-4 text-emerald-600">{u.successful_calls.toLocaleString()}</td>
                    <td className="py-2 pr-4 text-red-600">{u.failed_calls.toLocaleString()}</td>
                    <td className="py-2 pr-4 text-[var(--fc-text-muted)]">{u.total_input_tokens.toLocaleString()}</td>
                    <td className="py-2 pr-4 text-[var(--fc-text-muted)]">{u.total_output_tokens.toLocaleString()}</td>
                    <td className="py-2 pr-4 text-xs text-[var(--fc-text-muted)]">
                      {u.last_used ? new Date(u.last_used).toLocaleDateString() : '—'}
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        )}
      </div>

      {/* Change Package Modal */}
      {changeModalOpen && (
        <div className="fixed inset-0 z-50 flex items-center justify-center bg-black/50 p-4" onClick={() => setChangeModalOpen(false)}>
          <div className="w-full max-w-2xl rounded-2xl bg-[var(--fc-surface)] p-6 shadow-xl max-h-[85vh] overflow-y-auto" onClick={(e) => e.stopPropagation()}>
            <h3 className="mb-4 text-lg font-bold text-[var(--fc-text-heading)]">Change Package</h3>

            {/* Base package selection */}
            <div className="space-y-2">
              <div className="text-xs font-semibold uppercase tracking-wide text-[var(--fc-text-muted)]">Base Package</div>
              {basePackages.map((pkg) => {
                const colors = PACKAGE_COLORS[pkg.package_key] || PACKAGE_COLORS.default;
                return (
                  <label
                    key={pkg.id}
                    className={`flex cursor-pointer items-center gap-3 rounded-lg border p-3 transition ${
                      selectedPackage === pkg.package_key
                        ? `${colors.border} ${colors.bg}`
                        : 'border-[var(--fc-border)] hover:bg-[var(--fc-surface-soft)]'
                    }`}
                  >
                    <input
                      type="radio"
                      name="basePackage"
                      className="sr-only"
                      checked={selectedPackage === pkg.package_key}
                      onChange={() => setSelectedPackage(pkg.package_key)}
                    />
                    <div className="flex-1">
                      <div className="text-sm font-semibold text-[var(--fc-text-heading)]">{pkg.display_name}</div>
                      <div className="text-xs text-[var(--fc-text-muted)]">{pkg.description}</div>
                    </div>
                    <div className="text-right text-xs">
                      <div className="font-semibold">{formatPrice(pkg.price_monthly_cents, pkg.currency)}/mo</div>
                      <div className="text-[var(--fc-text-muted)]">{formatPrice(pkg.price_annual_cents, pkg.currency)}/yr</div>
                    </div>
                  </label>
                );
              })}
            </div>

            {/* Billing cycle */}
            <div className="mt-4">
              <div className="text-xs font-semibold uppercase tracking-wide text-[var(--fc-text-muted)]">Billing Cycle</div>
              <div className="mt-2 flex gap-2">
                {['monthly', 'annual'].map((cycle) => (
                  <button
                    key={cycle}
                    onClick={() => setSelectedBillingCycle(cycle)}
                    className={`rounded-lg border px-4 py-2 text-sm font-semibold capitalize ${
                      selectedBillingCycle === cycle
                        ? 'border-[var(--fc-primary)] bg-[var(--fc-primary)] text-white'
                        : 'border-[var(--fc-border)] text-[var(--fc-text-body)] hover:bg-[var(--fc-surface-soft)]'
                    }`}
                  >
                    {cycle}
                  </button>
                ))}
              </div>
            </div>

            {/* Add-ons */}
            {selectedPackage !== 'complete_campus' && addonPackages.length > 0 && (
              <div className="mt-4">
                <div className="text-xs font-semibold uppercase tracking-wide text-[var(--fc-text-muted)]">Add-ons</div>
                <div className="mt-2 space-y-2">
                  {addonPackages.map((addon) => (
                    <label
                      key={addon.id}
                      className="flex cursor-pointer items-center gap-3 rounded-lg border border-[var(--fc-border)] p-3 hover:bg-[var(--fc-surface-soft)]"
                    >
                      <input
                        type="checkbox"
                        className="rounded"
                        checked={selectedAddons.includes(addon.package_key)}
                        onChange={() => handleToggleAddon(addon.package_key)}
                      />
                      <div className="flex-1">
                        <div className="text-sm font-semibold text-[var(--fc-text-heading)]">{addon.display_name}</div>
                        <div className="text-xs text-[var(--fc-text-muted)]">{addon.description}</div>
                      </div>
                      <div className="text-right text-xs">
                        <div className="font-semibold">{formatPrice(addon.price_monthly_cents, addon.currency)}/mo</div>
                      </div>
                    </label>
                  ))}
                </div>
              </div>
            )}
            {selectedPackage === 'complete_campus' && (
              <div className="mt-4 rounded-lg bg-emerald-50 border border-emerald-200 p-3 text-sm text-emerald-700">
                <CheckCircleIcon className="inline h-4 w-4 mr-1" />
                Complete Campus includes all add-ons automatically.
              </div>
            )}

            <div className="mt-6 flex justify-end gap-3">
              <button
                onClick={() => setChangeModalOpen(false)}
                className="rounded-lg border border-[var(--fc-border)] px-4 py-2 text-sm font-semibold text-[var(--fc-text-body)] hover:bg-[var(--fc-surface-soft)]"
              >
                Cancel
              </button>
              <button
                onClick={handleConfirmChange}
                className="rounded-lg bg-[var(--fc-primary)] px-4 py-2 text-sm font-semibold text-white hover:opacity-90"
              >
                Review Changes
              </button>
            </div>
          </div>
        </div>
      )}

      {/* Confirmation Dialog */}
      <ConfirmationDialog
        isOpen={confirmOpen}
        onClose={() => setConfirmOpen(false)}
        onConfirm={handleChangePackage}
        title="Confirm Package Change"
        description={`Change from "${currentPackage?.display_name || currentPackageKey}" to "${packages.find((p) => p.package_key === selectedPackage)?.display_name || selectedPackage}"${selectedAddons.length > 0 ? ` with ${selectedAddons.length} add-on(s)` : ''}. This will update your entitlements immediately.`}
        confirmText="Confirm Change"
        variant="warning"
        loading={changing}
      />
    </div>
  );
}
