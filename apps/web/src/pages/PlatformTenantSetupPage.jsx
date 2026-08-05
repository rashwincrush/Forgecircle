/**
 * PlatformTenantSetupPage.jsx
 *
 * P0 CIRCLE-1037 — 4-step guided wizard for platform admins to create a tenant,
 * select a package, and invite the first institute owner.
 *
 * Steps:
 *  1. Institution Details (name, slug, discipline, color, domain, logo)
 *  2. Package Selection (Starter / Growth / Enterprise)
 *  3. First Owner Invite (email)
 *  4. Review & Create
 *
 * RPCs: provision_tenant_with_package, provision-tenant-owner (edge function)
 */

import React, { useState, useEffect } from 'react';
import { useNavigate } from 'react-router-dom';
import { supabase } from '../utils/supabase';
import logger from '../utils/logger';

// Fallback disciplines if DB fetch fails — matches canonical disciplines table
const FALLBACK_DISCIPLINES = [
  { key: 'generic', label: 'Generic / Other' },
  { key: 'engineering', label: 'Engineering' },
  { key: 'management', label: 'Business / Management' },
  { key: 'medical', label: 'Medicine / Healthcare' },
  { key: 'law', label: 'Law' },
  { key: 'marine', label: 'Maritime' },
];

const PACKAGES = [
  {
    key: 'alumni_connect',
    label: 'Alumni Connect',
    description: 'Alumni directory, groups, events, messaging, mentorship, and job referral network.',
    color: '#2563EB',
  },
  {
    key: 'placements',
    label: 'Placements',
    description: 'Placement drives, company CRM, applicant tracking, batch eligibility, and placement reports.',
    color: '#10b981',
  },
  {
    key: 'complete_campus',
    label: 'Complete Campus',
    description: 'Everything in Alumni Connect + Placements, cross-module analytics, and all add-ons included.',
    color: '#475569',
  },
];

const STEPS = [
  'Institution Details',
  'Package Selection',
  'First Owner Invite',
  'Review & Create',
];

export default function PlatformTenantSetupPage() {
  const navigate = useNavigate();
  const [step, setStep] = useState(1);
  const [submitting, setSubmitting] = useState(false);
  const [error, setError] = useState(null);
  const [created, setCreated] = useState(false);
  const [disciplines, setDisciplines] = useState(FALLBACK_DISCIPLINES);

  useEffect(() => {
    let mounted = true;
    supabase
      .from('disciplines')
      .select('discipline_key, display_name')
      .eq('is_active', true)
      .order('sort_order', { ascending: true })
      .then(({ data, error: fetchErr }) => {
        if (!mounted) return;
        if (fetchErr || !data || data.length === 0) {
          logger.warn('Disciplines fetch failed, using fallback', fetchErr);
          return;
        }
        setDisciplines(data.map((d) => ({ key: d.discipline_key, label: d.display_name })));
      })
      .catch((err) => logger.warn('Disciplines fetch error, using fallback', err));
    return () => { mounted = false; };
  }, []);

  const [form, setForm] = useState({
    name: '',
    slug: '',
    discipline: 'generic',
    primaryColor: '#2563EB',
    domain: '',
    logoUrl: '',
    plan: 'alumni_connect',
    addonKeys: [],
    billingCycle: 'monthly',
    ownerEmail: '',
  });

  const handleChange = (e) => {
    const { name, value } = e.target;
    setForm((prev) => ({ ...prev, [name]: value }));
    setError(null);
  };

  const handleSlugBlur = () => {
    setForm((prev) => ({
      ...prev,
      slug: prev.slug
        .toLowerCase()
        .replace(/[^a-z0-9-]+/g, '-')
        .replace(/^-+|-+$/g, ''),
    }));
  };

  const validateStep = () => {
    if (step === 1) {
      if (!form.name.trim()) return 'Institution name is required.';
      if (!form.slug.trim() || form.slug.length < 2) return 'Slug must be at least 2 characters.';
    }
    if (step === 3) {
      const email = form.ownerEmail.trim().toLowerCase();
      if (!email || !email.includes('@')) return 'A valid owner email is required.';
    }
    return null;
  };

  const handleNext = () => {
    const err = validateStep();
    if (err) {
      setError(err);
      return;
    }
    if (step < STEPS.length) setStep((s) => s + 1);
  };

  const handleBack = () => {
    if (step > 1) setStep((s) => s - 1);
    setError(null);
  };

  const handleSubmit = async (e) => {
    e.preventDefault();
    setSubmitting(true);
    setError(null);

    try {
      // Use the canonical provision_tenant_with_package RPC (single call)
      const { data: tenantId, error: createError } = await supabase.rpc('provision_tenant_with_package', {
        p_slug: form.slug,
        p_name: form.name.trim(),
        p_package_key: form.plan,
        p_addon_keys: form.addonKeys,
        p_billing_cycle: form.billingCycle,
        p_owner_email: form.ownerEmail.trim().toLowerCase(),
        p_owner_first_name: null,
        p_owner_last_name: null,
        p_domain: form.domain?.trim() || null,
        p_primary_color: form.primaryColor,
        p_logo_url: form.logoUrl?.trim() || null,
        p_discipline: form.discipline,
        p_settings: {},
      });

      if (createError) throw createError;
      if (!tenantId) throw new Error('Tenant creation did not return an ID.');

      // Send owner invitation email via edge function
      if (form.ownerEmail?.trim()) {
        try {
          const { error: inviteError } = await supabase.functions.invoke('provision-tenant-owner', {
            body: {
              tenant_id: tenantId,
              owner_email: form.ownerEmail.trim().toLowerCase(),
              owner_first_name: null,
              owner_last_name: null,
            },
          });
          if (inviteError) {
            logger.warn('Owner invitation email failed (tenant was created)', { tenantId, inviteError });
          } else {
            logger.info('Owner invitation email sent', { tenantId, email: form.ownerEmail });
          }
        } catch (inviteErr) {
          logger.warn('Owner invitation edge function error (tenant was created)', { tenantId, inviteErr });
        }
      }

      logger.info('Platform tenant created with owner invite', {
        tenantId,
        plan: form.plan,
        ownerEmail: form.ownerEmail,
      });

      setCreated(true);
      setTimeout(() => navigate('/platform/tenants', { replace: true }), 1500);
    } catch (err) {
      logger.error('Platform tenant setup failed', err);
      setError(err?.message || 'Institution setup failed. Please try again.');
    } finally {
      setSubmitting(false);
    }
  };

  const selectedPackage = PACKAGES.find((p) => p.key === form.plan);

  const renderStep = () => {
    switch (step) {
      case 1:
        return (
          <div className="space-y-5">
            <label className="block">
              <span className="text-sm font-medium text-[var(--fc-text-body)]">Institution name <span className="text-red-500">*</span></span>
              <input
                type="text"
                name="name"
                value={form.name}
                onChange={handleChange}
                placeholder="MIT Alumni Network"
                className="mt-1 w-full rounded-md border border-[var(--fc-border)] bg-[var(--fc-surface)] p-2.5 text-[var(--fc-text-body)]"
                required
              />
            </label>

            <label className="block">
              <span className="text-sm font-medium text-[var(--fc-text-body)]">Slug <span className="text-red-500">*</span></span>
              <input
                type="text"
                name="slug"
                value={form.slug}
                onChange={handleChange}
                onBlur={handleSlugBlur}
                placeholder="mit-alumni"
                className="mt-1 w-full rounded-md border border-[var(--fc-border)] bg-[var(--fc-surface)] p-2.5 text-[var(--fc-text-body)] lowercase"
                required
              />
            </label>

            <label className="block">
              <span className="text-sm font-medium text-[var(--fc-text-body)]">Discipline</span>
              <select
                name="discipline"
                value={form.discipline}
                onChange={handleChange}
                className="mt-1 w-full rounded-md border border-[var(--fc-border)] bg-[var(--fc-surface)] p-2.5 text-[var(--fc-text-body)]"
              >
                {disciplines.map((d) => (
                  <option key={d.key} value={d.key}>{d.label}</option>
                ))}
              </select>
            </label>

            <div className="flex items-center gap-4">
              <label className="block flex-1">
                <span className="text-sm font-medium text-[var(--fc-text-body)]">Primary color</span>
                <input
                  type="color"
                  name="primaryColor"
                  value={form.primaryColor}
                  onChange={handleChange}
                  className="mt-1 h-10 w-full rounded-md border border-[var(--fc-border)] bg-[var(--fc-surface)] p-1"
                />
              </label>

              <label className="block flex-[2]">
                <span className="text-sm font-medium text-[var(--fc-text-body)]">Color hex</span>
                <input
                  type="text"
                  name="primaryColor"
                  value={form.primaryColor}
                  onChange={handleChange}
                  className="mt-1 w-full rounded-md border border-[var(--fc-border)] bg-[var(--fc-surface)] p-2.5 text-[var(--fc-text-body)]"
                />
              </label>
            </div>

            <label className="block">
              <span className="text-sm font-medium text-[var(--fc-text-body)]">Domain (optional)</span>
              <input
                type="text"
                name="domain"
                value={form.domain}
                onChange={handleChange}
                placeholder="alumni.mit.edu"
                className="mt-1 w-full rounded-md border border-[var(--fc-border)] bg-[var(--fc-surface)] p-2.5 text-[var(--fc-text-body)]"
              />
            </label>

            <label className="block">
              <span className="text-sm font-medium text-[var(--fc-text-body)]">Logo URL (optional)</span>
              <input
                type="text"
                name="logoUrl"
                value={form.logoUrl}
                onChange={handleChange}
                placeholder="https://..."
                className="mt-1 w-full rounded-md border border-[var(--fc-border)] bg-[var(--fc-surface)] p-2.5 text-[var(--fc-text-body)]"
              />
            </label>
          </div>
        );

      case 2:
        return (
          <div className="space-y-4">
            <div className="grid gap-4 sm:grid-cols-3">
              {PACKAGES.map((pkg) => (
                <button
                  key={pkg.key}
                  type="button"
                  onClick={() => setForm((prev) => ({ ...prev, plan: pkg.key }))}
                  className={`rounded-xl border-2 p-4 text-left transition ${
                    form.plan === pkg.key
                      ? 'border-[var(--fc-primary)] bg-[var(--fc-primary)]/10'
                      : 'border-[var(--fc-border)] bg-[var(--fc-surface)] hover:border-[var(--fc-primary)]/50'
                  }`}
                >
                  <div className="mb-2 h-3 w-3 rounded-full" style={{ background: pkg.color }} />
                  <h3 className="font-semibold text-[var(--fc-text-heading)]">{pkg.label}</h3>
                  <p className="mt-1 text-sm text-[var(--fc-text-muted)]">{pkg.description}</p>
                  {form.plan === pkg.key && (
                    <span className="mt-3 inline-block text-sm font-medium text-[var(--fc-primary)]">Selected</span>
                  )}
                </button>
              ))}
            </div>

            <label className="block">
              <span className="text-sm font-medium text-[var(--fc-text-body)]">Billing cycle</span>
              <select
                name="billingCycle"
                value={form.billingCycle}
                onChange={handleChange}
                className="mt-1 w-full rounded-md border border-[var(--fc-border)] bg-[var(--fc-surface)] p-2.5 text-[var(--fc-text-body)]"
              >
                <option value="monthly">Monthly</option>
                <option value="annual">Annual</option>
              </select>
            </label>
          </div>
        );

      case 3:
        return (
          <div className="space-y-5">
            <p className="text-sm text-[var(--fc-text-muted)]">
              The first owner will be invited as <strong>Institute Owner</strong>. They can add other admins and members.
            </p>
            <label className="block">
              <span className="text-sm font-medium text-[var(--fc-text-body)]">Owner email <span className="text-red-500">*</span></span>
              <input
                type="email"
                name="ownerEmail"
                value={form.ownerEmail}
                onChange={handleChange}
                placeholder="director@mit.edu"
                className="mt-1 w-full rounded-md border border-[var(--fc-border)] bg-[var(--fc-surface)] p-2.5 text-[var(--fc-text-body)]"
                required
              />
            </label>
          </div>
        );

      case 4:
        return (
          <div className="space-y-4 rounded-xl border border-[var(--fc-border)] bg-[var(--fc-surface)] p-5">
            <h3 className="font-semibold text-[var(--fc-text-heading)]">Review</h3>
            <ReviewRow label="Name" value={form.name} />
            <ReviewRow label="Slug" value={form.slug} />
            <ReviewRow label="Discipline" value={form.discipline} />
            <ReviewRow label="Primary color" value={form.primaryColor} />
            <ReviewRow label="Domain" value={form.domain || '—'} />
            <ReviewRow label="Logo URL" value={form.logoUrl || '—'} />
            <ReviewRow
              label="Package"
              value={selectedPackage ? `${selectedPackage.label} (${selectedPackage.key})` : form.plan}
            />
            <ReviewRow label="First owner" value={form.ownerEmail} />
          </div>
        );

      default:
        return null;
    }
  };

  return (
    <div className="min-h-screen bg-[var(--fc-bg)] p-6 text-[var(--fc-text-body)]">
      <div className="mx-auto max-w-2xl">
        <h1 className="mb-2 text-2xl font-bold text-[var(--fc-text-heading)]">Create New Institution</h1>
        <p className="mb-6 text-sm text-[var(--fc-text-muted)]">
          Step {step} of {STEPS.length}: {STEPS[step - 1]}
        </p>

        {/* Stepper */}
        <div className="mb-8 flex items-center justify-between">
          {STEPS.map((label, idx) => {
            const isActive = idx + 1 === step;
            const isDone = idx + 1 < step;
            return (
              <div key={label} className="flex flex-1 flex-col items-center">
                <div
                  className={`flex h-8 w-8 items-center justify-center rounded-full text-sm font-semibold ${
                    isActive
                      ? 'bg-[var(--fc-primary)] text-white'
                      : isDone
                        ? 'bg-[var(--fc-success)] text-white'
                        : 'bg-[var(--fc-surface)] text-[var(--fc-text-muted)] border border-[var(--fc-border)]'
                  }`}
                >
                  {isDone ? '✓' : idx + 1}
                </div>
                <span className={`mt-2 hidden text-xs sm:block ${isActive ? 'text-[var(--fc-primary)]' : 'text-[var(--fc-text-muted)]'}`}>
                  {label}
                </span>
              </div>
            );
          })}
        </div>

        {created ? (
          <div className="rounded-xl border border-[var(--fc-success)] bg-[var(--fc-success)]/10 p-6 text-center">
            <h2 className="text-xl font-semibold text-[var(--fc-success)]">Institution created!</h2>
            <p className="mt-2 text-sm text-[var(--fc-text-body)]">
              The owner invitation has been sent to {form.ownerEmail}. Redirecting to institutions…
            </p>
          </div>
        ) : (
          <form onSubmit={step === 4 ? handleSubmit : (e) => { e.preventDefault(); handleNext(); }}>
            {renderStep()}

            {error && (
              <div className="mt-5 rounded-lg border border-red-200 bg-red-50 p-3 text-sm text-red-700">
                {error}
              </div>
            )}

            <div className="mt-8 flex items-center justify-between">
              <button
                type="button"
                onClick={step === 1 ? () => navigate('/platform/tenants') : handleBack}
                className="rounded-lg border border-[var(--fc-border)] bg-[var(--fc-surface)] px-5 py-2.5 text-sm font-medium text-[var(--fc-text-body)] hover:bg-[var(--fc-hover)]"
              >
                {step === 1 ? 'Cancel' : 'Back'}
              </button>

              {step < 4 ? (
                <button
                  type="button"
                  onClick={handleNext}
                  className="rounded-lg bg-[var(--fc-primary)] px-5 py-2.5 text-sm font-medium text-white hover:opacity-90"
                >
                  Next
                </button>
              ) : (
                <button
                  type="submit"
                  disabled={submitting}
                  className="rounded-lg bg-[var(--fc-primary)] px-5 py-2.5 text-sm font-medium text-white hover:opacity-90 disabled:opacity-50"
                >
                  {submitting ? 'Creating…' : 'Create Institution & Invite Owner'}
                </button>
              )}
            </div>
          </form>
        )}
      </div>
    </div>
  );
}

function ReviewRow({ label, value }) {
  return (
    <div className="flex justify-between border-b border-[var(--fc-border)] pb-2 last:border-0 last:pb-0">
      <span className="text-sm text-[var(--fc-text-muted)]">{label}</span>
      <span className="text-sm font-medium text-[var(--fc-text-body)]">{value}</span>
    </div>
  );
}
