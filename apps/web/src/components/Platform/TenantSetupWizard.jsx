import React, { useEffect, useState } from 'react';
import PropTypes from 'prop-types';
import { useNavigate, Link } from 'react-router-dom';
import { supabase } from '../../utils/supabase';
import logger from '../../utils/logger';
import { toast } from 'react-hot-toast';
import { formatCurrency } from '../../utils/money';
import { isValidEmail } from '../../utils/validators';
import {
  BuildingOffice2Icon,
  CheckCircleIcon,
  ChevronLeftIcon,
  ChevronRightIcon,
  ExclamationTriangleIcon,
  PlusIcon,
  SwatchIcon,
  TagIcon,
} from '@heroicons/react/24/outline';

const packageColors = {
  alumni_connect: 'bg-slate-800',
  placements: 'bg-slate-700',
  complete_campus: 'bg-slate-600',
};

const packageClasses = {
  alumni_connect: 'border-blue-600 ring-2 ring-offset-2 ring-blue-200',
  placements: 'border-slate-700 ring-2 ring-offset-2 ring-slate-200',
  complete_campus: 'border-violet-600 ring-2 ring-offset-2 ring-violet-200',
};

const addonColors = {
  alumni_giving: 'bg-slate-1000',
  accreditation: 'bg-slate-600',
  languages: 'bg-cyan-500',
};

function slugify(input) {
  return input
    ?.toLowerCase()
    .replace(/[^a-z0-9-]+/g, '-')
    .replace(/^-+|-+$/g, '')
    .slice(0, 50) || '';
}

function Input({ label, value, onChange, placeholder, type = 'text', error, hint, required }) {
  return (
    <label className="block">
      <span className="block text-sm font-medium text-slate-800 mb-1">{label}{required && <span className="text-slate-800 ml-0.5">*</span>}</span>
      {hint && <span className="block text-xs text-slate-800 mb-1">{hint}</span>}
      <input
        type={type}
        value={value || ''}
        onChange={(e) => onChange(e.target.value)}
        placeholder={placeholder}
        aria-label={label}
        className={`w-full rounded-lg border px-3 py-2 text-sm focus:outline-none focus:ring-2 ${error ? 'border-red-300 focus:ring-red-200' : 'border-slate-300 focus:ring-blue-200 focus:border-slate-700'}`}
      />
      {error && <span className="block text-xs text-slate-800 mt-1">{error}</span>}
    </label>
  );
}

const Step1InstitutionDetails = React.memo(function Step1InstitutionDetails({ form, onChange, errors }) {
  return (
    <div className="space-y-5">
      <div className="grid grid-cols-1 md:grid-cols-2 gap-5">
        <Input
          label="Institution Name"
          value={form.name}
          onChange={(v) => {
            onChange('name', v);
            if (!form.slugManuallyEdited) onChange('slug', slugify(v));
          }}
          placeholder="e.g. Ashwin Institute of Technology"
          error={errors.name}
          required
        />
        <Input
          label="Slug"
          value={form.slug}
          onChange={(v) => {
            onChange('slug', slugify(v));
            onChange('slugManuallyEdited', true);
          }}
          placeholder="ashwin-institute-of-technology"
          error={errors.slug}
          hint="Used in URLs and subdomains."
          required
        />
      </div>
      <div className="grid grid-cols-1 md:grid-cols-2 gap-5">
        <Input
          label="Domain (optional)"
          value={form.domain}
          onChange={(v) => onChange('domain', v)}
          placeholder="ait.edu.in"
          error={errors.domain}
        />
        <Input
          label="Discipline"
          value={form.discipline}
          onChange={(v) => onChange('discipline', v)}
          placeholder="generic"
          error={errors.discipline}
        />
      </div>
      <label className="block">
        <span className="block text-sm font-medium text-slate-800 mb-1">Primary Brand Color</span>
        <div className="flex items-center gap-3">
          <input
            type="color"
            value={form.primaryColor}
            onChange={(e) => onChange('primaryColor', e.target.value)}
            aria-label="Primary brand color picker"
            className="w-12 h-10 rounded border border-slate-300 p-1"
          />
          <input
            type="text"
            value={form.primaryColor}
            onChange={(e) => onChange('primaryColor', e.target.value)}
            aria-label="Primary brand color hex value"
            className="flex-1 rounded-lg border border-slate-300 px-3 py-2 text-sm focus:outline-none focus:ring-2 focus:ring-blue-200 focus:border-slate-700"
          />
        </div>
      </label>
      <Input
        label="Logo URL (optional)"
        value={form.logoUrl}
        onChange={(v) => onChange('logoUrl', v)}
        placeholder="https://..."
        error={errors.logoUrl}
      />
    </div>
  );
});

const Step2PackageSelection = React.memo(function Step2PackageSelection({ packages, addons, form, onChange }) {
  const selectedAddons = new Set(form.addonKeys || []);

  return (
    <div className="space-y-8">
      <div>
        <h3 className="text-base font-semibold text-slate-900 mb-3 flex items-center gap-2">
          <TagIcon className="w-5 h-5 text-slate-800" /> Base Package
        </h3>
        <div className="grid grid-cols-1 md:grid-cols-3 gap-4">
          {packages.map((pkg) => {
            const selected = form.packageKey === pkg.package_key;
            return (
              <button
                key={pkg.package_key}
                type="button"
                onClick={() => onChange('packageKey', pkg.package_key)}
                className={`text-left rounded-xl border-2 p-4 transition-all ${selected ? (packageClasses[pkg.package_key] || 'border-slate-600 ring-2 ring-offset-2 ring-slate-200') : 'border-slate-200 hover:border-slate-300'}`}
              >
                <div className={`w-10 h-10 rounded-lg ${packageColors[pkg.package_key] || 'bg-slate-500'} flex items-center justify-center text-white mb-3`}>
                  <BuildingOffice2Icon className="w-6 h-6" />
                </div>
                <div className="font-semibold text-slate-900">{pkg.display_name}</div>
                <div className="text-sm text-slate-800 line-clamp-2">{pkg.description}</div>
                <div className="mt-3 text-sm font-medium text-slate-900">
                  {form.billingCycle === 'monthly'
                    ? formatCurrency(pkg.price_monthly_cents, pkg.currency)
                    : formatCurrency(pkg.price_annual_cents, pkg.currency)}
                  <span className="text-slate-800 font-normal">{form.billingCycle === 'monthly' ? ' / month' : ' / year'}</span>
                </div>
                {selected && <CheckCircleIcon className="w-5 h-5 text-slate-800 mt-2" />}
              </button>
            );
          })}
        </div>
      </div>

      <div>
        <h3 className="text-base font-semibold text-slate-900 mb-3 flex items-center gap-2">
          <PlusIcon className="w-5 h-5 text-slate-800" /> Add-ons
        </h3>
        <div className="space-y-3">
          {addons.map((addon) => {
            const selected = selectedAddons.has(addon.package_key);
            return (
              <button
                key={addon.package_key}
                type="button"
                onClick={() => {
                  const next = new Set(selectedAddons);
                  if (selected) next.delete(addon.package_key);
                  else next.add(addon.package_key);
                  onChange('addonKeys', Array.from(next));
                }}
                className={`flex w-full items-center justify-between rounded-xl border p-4 transition-all ${selected ? 'border-slate-400 bg-slate-50' : 'border-slate-200 hover:border-slate-300'}`}
              >
                <div className="flex items-center gap-3">
                  <div className={`w-9 h-9 rounded-lg ${addonColors[addon.package_key] || 'bg-slate-500'} flex items-center justify-center text-white`}>
                    <SwatchIcon className="w-5 h-5" />
                  </div>
                  <div className="text-left">
                    <div className="font-medium text-slate-900">{addon.display_name}</div>
                    <div className="text-xs text-slate-800">{addon.description}</div>
                  </div>
                </div>
                <div className="flex items-center gap-3">
                  <span className="text-sm font-medium text-slate-800">
                    {form.billingCycle === 'monthly'
                      ? formatCurrency(addon.price_monthly_cents, addon.currency)
                      : formatCurrency(addon.price_annual_cents, addon.currency)}
                  </span>
                  <div className={`w-5 h-5 rounded border-2 flex items-center justify-center ${selected ? 'bg-slate-800 border-blue-600' : 'border-slate-300'}`}>
                    {selected && <CheckCircleIcon className="w-4 h-4 text-white" />}
                  </div>
                </div>
              </button>
            );
          })}
        </div>
      </div>

      <div>
        <h3 className="text-base font-semibold text-slate-900 mb-3">Billing Cycle</h3>
        <div className="flex gap-4">
          {['monthly', 'annual'].map((cycle) => (
            <button
              key={cycle}
              type="button"
              onClick={() => onChange('billingCycle', cycle)}
              className={`px-4 py-2 rounded-lg border text-sm font-medium capitalize ${form.billingCycle === cycle ? 'bg-slate-800 text-white border-blue-600' : 'bg-white text-slate-800 border-slate-300 hover:bg-slate-50'}`}
            >
              {cycle}
            </button>
          ))}
        </div>
      </div>
    </div>
  );
});

function Step3OwnerInvite({ form, onChange, errors }) {
  return (
    <div className="space-y-5">
      <div className="bg-slate-50 rounded-xl p-4 text-sm text-slate-800 border border-slate-200">
        The first owner will be invited as <strong>institute_owner</strong> and can manage the tenant.
      </div>
      <div className="grid grid-cols-1 md:grid-cols-2 gap-5">
        <Input
          label="Owner Email"
          value={form.ownerEmail}
          onChange={(v) => onChange('ownerEmail', v)}
          placeholder="owner@institution.edu"
          error={errors.ownerEmail}
          required
        />
        <Input
          label="Owner First Name"
          value={form.ownerFirstName}
          onChange={(v) => onChange('ownerFirstName', v)}
          placeholder="Priya"
        />
      </div>
      <div className="grid grid-cols-1 md:grid-cols-2 gap-5">
        <Input
          label="Owner Last Name"
          value={form.ownerLastName}
          onChange={(v) => onChange('ownerLastName', v)}
          placeholder="Sharma"
        />
        <div className="flex items-end text-sm text-slate-800">
          <span>Optional — used in the invitation email.</span>
        </div>
      </div>
    </div>
  );
}

function Step4ReviewCreate({ packages, addons, form }) {
  const selectedPackage = packages.find((p) => p.package_key === form.packageKey);
  const selectedAddons = (form.addonKeys || []).map((k) => addons.find((a) => a.package_key === k)).filter(Boolean);
  return (
    <div className="space-y-5">
      <h3 className="text-base font-semibold text-slate-900">Review & Create</h3>
      <dl className="divide-y divide-slate-100 text-sm">
        <div className="flex justify-between py-2">
          <dt className="text-slate-800">Institution</dt>
          <dd className="font-medium text-slate-900">{form.name}</dd>
        </div>
        <div className="flex justify-between py-2">
          <dt className="text-slate-800">Slug</dt>
          <dd className="font-medium text-slate-900">{form.slug}</dd>
        </div>
        <div className="flex justify-between py-2">
          <dt className="text-slate-800">Package</dt>
          <dd className="font-medium text-slate-900">{selectedPackage?.display_name || form.packageKey}</dd>
        </div>
        <div className="flex justify-between py-2">
          <dt className="text-slate-800">Add-ons</dt>
          <dd className="font-medium text-slate-900">{selectedAddons.map((a) => a.display_name).join(', ') || 'None'}</dd>
        </div>
        <div className="flex justify-between py-2">
          <dt className="text-slate-800">Billing</dt>
          <dd className="font-medium text-slate-900 capitalize">{form.billingCycle}</dd>
        </div>
        <div className="flex justify-between py-2">
          <dt className="text-slate-800">Owner</dt>
          <dd className="font-medium text-slate-900">{form.ownerEmail || <span className="text-slate-800">Not set — required</span>}</dd>
        </div>
      </dl>
    </div>
  );
}

export default function TenantSetupWizard() {
  const navigate = useNavigate();
  const [step, setStep] = useState(1);
  const [loading, setLoading] = useState(false);
  const [submitting, setSubmitting] = useState(false);
  const [created, setCreated] = useState(false);
  const [createdTenantId, setCreatedTenantId] = useState(null);
  const [inviteFailed, setInviteFailed] = useState(false);
  const [resending, setResending] = useState(false);
  const [packages, setPackages] = useState([]);
  const [addons, setAddons] = useState([]);
  const [form, setForm] = useState({
    name: '',
    slug: '',
    slugManuallyEdited: false,
    domain: '',
    discipline: 'generic',
    primaryColor: '#0f172a', // matches var(--fc-primary); hex required for type="color" input
    logoUrl: '',
    packageKey: 'alumni_connect',
    addonKeys: [],
    billingCycle: 'annual',
    ownerEmail: '',
    ownerFirstName: '',
    ownerLastName: '',
  });
  const [errors, setErrors] = useState({});

  const STEPS = ['Institution Details', 'Package Selection', 'Owner Invite', 'Review & Create'];

  useEffect(() => {
    let isMounted = true;
    async function load() {
      setLoading(true);
      try {
        const [{ data: base }, { data: addOns }] = await Promise.all([
          supabase.from('packages').select('*').eq('is_active', true).eq('package_type', 'base').eq('is_default', false).order('tier_order', { ascending: true }),
          supabase.from('packages').select('*').eq('is_active', true).eq('package_type', 'addon').order('display_name', { ascending: true }),
        ]);
        if (!isMounted) return;
        setPackages(base || []);
        setAddons(addOns || []);
        if ((base || []).length === 1) setForm((f) => ({ ...f, packageKey: base[0].package_key }));
      } catch (err) {
        logger.error('Failed to load packages for wizard', err);
        toast.error('Could not load packages.');
      } finally {
        if (isMounted) setLoading(false);
      }
    }
    load();
    return () => { isMounted = false; };
  }, []);

  const onChange = (key, value) => setForm((f) => ({ ...f, [key]: value }));

  const validate = (targetStep = step) => {
    const nextErrors = {};
    if (targetStep >= 1) {
      if (!form.name?.trim()) nextErrors.name = 'Institution name is required.';
      if (!form.slug || form.slug.length < 2 || form.slug.length > 50) nextErrors.slug = 'Slug must be 2-50 characters.';
      if (form.domain && !/^[a-z0-9]([a-z0-9-]{0,61}[a-z0-9])?(\.[a-z0-9]([a-z0-9-]{0,61}[a-z0-9])?)+$/.test(form.domain)) nextErrors.domain = 'Invalid domain.';
    }
    if (targetStep >= 2) {
      if (!form.packageKey) nextErrors.packageKey = 'Select a base package.';
    }
    if (targetStep >= 3) {
      if (!form.ownerEmail?.trim()) {
        nextErrors.ownerEmail = 'Owner email is required to provision a tenant.';
      } else if (!isValidEmail(form.ownerEmail)) {
        nextErrors.ownerEmail = 'Invalid email.';
      }
    }
    setErrors(nextErrors);
    return Object.keys(nextErrors).length === 0;
  };

  const handleNext = () => {
    if (!validate(step)) return;
    setStep((s) => Math.min(s + 1, 4));
  };

  const handleBack = () => setStep((s) => Math.max(s - 1, 1));

  const handleSubmit = async () => {
    if (!validate(4)) return;
    const toastId = toast.loading('Provisioning tenant...');
    setSubmitting(true);
    try {
      const { data: tenantId, error } = await supabase.rpc('provision_tenant_with_package', {
        p_slug: form.slug,
        p_name: form.name.trim(),
        p_package_key: form.packageKey,
        p_addon_keys: form.addonKeys,
        p_billing_cycle: form.billingCycle,
        p_owner_email: form.ownerEmail.trim().toLowerCase(),
        p_owner_first_name: form.ownerFirstName.trim(),
        p_owner_last_name: form.ownerLastName.trim(),
        p_domain: form.domain?.trim() || null,
        p_primary_color: form.primaryColor,
        p_logo_url: form.logoUrl?.trim() || null,
        p_discipline: form.discipline,
        p_settings: {},
      });
      if (error) throw error;
      if (!tenantId) throw new Error('Tenant creation did not return an ID.');

      logger.info('Tenant provisioned via wizard', { tenantId, package: form.packageKey });
      setCreatedTenantId(tenantId);

      // Send owner invitation email via edge function
      // The RPC creates the tenant_invitations row; the edge function sends the actual email
      // Owner email is now required — this block always runs
      let inviteSucceeded = false;
      try {
        const { error: inviteError } = await supabase.functions.invoke('provision-tenant-owner', {
          body: {
            tenant_id: tenantId,
            owner_email: form.ownerEmail.trim().toLowerCase(),
            owner_first_name: form.ownerFirstName.trim() || null,
            owner_last_name: form.ownerLastName.trim() || null,
          },
        });
        if (inviteError) {
          logger.warn('Owner invitation email failed (tenant was created)', { tenantId, inviteError });
        } else {
          logger.info('Owner invitation email sent', { tenantId, email: form.ownerEmail });
          inviteSucceeded = true;
        }
      } catch (inviteErr) {
        logger.warn('Owner invitation edge function error (tenant was created)', { tenantId, inviteErr });
      }

      setInviteFailed(!inviteSucceeded);
      if (!inviteSucceeded) {
        toast.dismiss(toastId);
        toast('Owner invitation email could not be sent — use the Resend button below.', { icon: '⚠️', duration: 6000 });
      }

      setCreated(true);
      // Only auto-redirect if invite succeeded; otherwise stay on success screen for manual resend
      if (inviteSucceeded) {
        setTimeout(() => navigate('/platform/tenants', { replace: true }), 1500);
      }
    } catch (err) {
      logger.error('Tenant wizard submit failed', err);
      toast.dismiss(toastId);
      if (err.status === 401 || err.status === 403) {
        toast.error('Session expired. Please log in again.');
        window.location.href = '/login';
        return;
      }
      toast.error(err?.message || 'Institution provisioning failed.');
    } finally {
      toast.dismiss(toastId);
      setSubmitting(false);
    }
  };

  if (loading) {
    return (
      <div className="min-h-screen bg-slate-50 p-8 flex items-center justify-center">
        <div className="text-center text-slate-800">Loading packages...</div>
      </div>
    );
  }

  if (created) {
    const handleResendInvite = async () => {
      if (!createdTenantId || !form.ownerEmail?.trim()) return;
      setResending(true);
      try {
        const { error: inviteError } = await supabase.functions.invoke('provision-tenant-owner', {
          body: {
            tenant_id: createdTenantId,
            owner_email: form.ownerEmail.trim().toLowerCase(),
            owner_first_name: form.ownerFirstName.trim() || null,
            owner_last_name: form.ownerLastName.trim() || null,
          },
        });
        if (inviteError) throw inviteError;
        setInviteFailed(false);
        toast.success('Owner invitation email sent successfully.');
        setTimeout(() => navigate('/platform/tenants', { replace: true }), 1500);
      } catch (err) {
        logger.error('Resend owner invite failed', err);
        toast.error('Failed to resend invitation. You can retry or resend from the tenant management panel.');
      } finally {
        setResending(false);
      }
    };

    return (
      <div className="min-h-screen bg-slate-50 p-8 flex items-center justify-center">
        <div className="text-center max-w-md">
          <CheckCircleIcon className="w-16 h-16 text-slate-800 mx-auto mb-4" />
          <h2 className="text-2xl font-semibold text-slate-900">Institution created.</h2>
          {inviteFailed ? (
            <>
              <div className="mt-3 rounded-lg border border-slate-200 bg-slate-100 p-4 text-left">
                <div className="flex items-center gap-2 text-slate-900 font-medium text-sm">
                  <ExclamationTriangleIcon className="w-5 h-5 flex-shrink-0" />
                  Owner invite pending
                </div>
                <p className="text-xs text-slate-800 mt-1">
                  The invitation email to <strong>{form.ownerEmail}</strong> could not be sent.
                  The tenant is operational but has no active owner yet.
                </p>
              </div>
              <div className="mt-4 flex items-center justify-center gap-3">
                <button
                  onClick={handleResendInvite}
                  disabled={resending}
                  className="inline-flex items-center gap-2 rounded-lg bg-slate-800 px-4 py-2 text-sm font-medium text-white hover:bg-slate-900 disabled:opacity-50"
                >
                  {resending ? 'Sending...' : 'Resend owner invite'}
                </button>
                <button
                  onClick={() => navigate(`/platform/tenants/${createdTenantId}`, { replace: true })}
                  className="inline-flex items-center gap-2 rounded-lg border border-slate-300 px-4 py-2 text-sm font-medium text-slate-800 hover:bg-slate-50"
                >
                  Go to tenant details
                </button>
              </div>
            </>
          ) : (
            <p className="text-slate-800 mt-2">The owner will receive an invitation email. Redirecting...</p>
          )}
        </div>
      </div>
    );
  }

  return (
    <div className="min-h-screen bg-slate-50 p-6 md:p-8">
      <div className="max-w-3xl mx-auto">
        <div className="mb-8">
          <h1 className="text-2xl font-semibold text-slate-900">Create New Institution</h1>
          <p className="text-slate-800 mt-1">Step {step} of {STEPS.length}: {STEPS[step - 1]}</p>
        </div>

        <div className="mb-6">
          <div className="flex items-center gap-2">
            {STEPS.map((s, i) => (
              <React.Fragment key={s}>
                <div className={`flex-1 h-2 rounded-full ${i + 1 <= step ? 'bg-slate-800' : 'bg-slate-200'}`} />
                {i < STEPS.length - 1 && <div className="w-2" />}
              </React.Fragment>
            ))}
          </div>
        </div>

        <div className="bg-white rounded-xl border border-slate-200 p-6 md:p-8 shadow-sm">
          {step === 1 && <Step1InstitutionDetails form={form} onChange={onChange} errors={errors} />}
          {step === 2 && <Step2PackageSelection packages={packages} addons={addons} form={form} onChange={onChange} />}
          {step === 3 && <Step3OwnerInvite form={form} onChange={onChange} errors={errors} />}
          {step === 4 && <Step4ReviewCreate packages={packages} addons={addons} form={form} />}

          <div className="mt-8 flex items-center justify-between">
            <div className="flex items-center gap-3">
              <button
                type="button"
                onClick={handleBack}
                disabled={step === 1 || submitting}
                aria-label="Go back to previous step"
                className={`flex items-center gap-1 px-4 py-2 rounded-lg border text-sm font-medium ${step === 1 ? 'invisible' : 'bg-white text-slate-800 border-slate-300 hover:bg-slate-50'}`}
              >
                <ChevronLeftIcon className="w-4 h-4" /> Back
              </button>
              <Link to="/platform/tenants" className="v3-btn-secondary">Cancel</Link>
            </div>

            {step < 4 ? (
              <button
                type="button"
                onClick={handleNext}
                disabled={submitting}
                aria-label="Go to next step"
                className="flex items-center gap-1 px-5 py-2 rounded-lg bg-slate-800 text-white text-sm font-medium hover:bg-slate-900 disabled:opacity-50"
              >
                Next <ChevronRightIcon className="w-4 h-4" />
              </button>
            ) : (
              <button
                type="button"
                onClick={handleSubmit}
                disabled={submitting}
                aria-label="Create institution"
                className="flex items-center gap-1 px-5 py-2 rounded-lg bg-slate-700 text-white text-sm font-medium hover:bg-slate-900 disabled:opacity-50"
              >
                {submitting ? 'Creating...' : 'Create Institution'}
              </button>
            )}
          </div>
        </div>
      </div>
    </div>
  );
}

Input.propTypes = {
  label: PropTypes.string,
  value: PropTypes.string,
  onChange: PropTypes.func,
  type: PropTypes.string,
  error: PropTypes.string,
  placeholder: PropTypes.string,
  required: PropTypes.bool,
};

Step1InstitutionDetails.propTypes = {
  form: PropTypes.object,
  onChange: PropTypes.func,
  errors: PropTypes.object,
};

Step2PackageSelection.propTypes = {
  packages: PropTypes.array,
  addons: PropTypes.array,
  form: PropTypes.object,
  onChange: PropTypes.func,
};

Step3OwnerInvite.propTypes = {
  form: PropTypes.object,
  onChange: PropTypes.func,
  errors: PropTypes.object,
};

TenantSetupWizard.propTypes = {};
